# An order is the root of a sale: line items with price snapshots, payments and
# an immutable event timeline. Status transitions are driven exclusively by
# OrderLifecycle so every move is validated and audited.
class Order < ApplicationRecord
  include BusinessScoped
  include TenantChild

  enum :order_type, { local: "local", service_visit: "service_visit", pickup: "pickup" }, default: :local
  enum :status, {
    draft: "draft",
    open: "open",
    partially_paid: "partially_paid",
    paid: "paid",
    in_kitchen: "in_kitchen",
    ready: "ready",
    completed: "completed",
    cancelled: "cancelled",
    refunded: "refunded"
  }, default: :draft
  enum :kitchen_status, { pending: "pending", in_progress: "in_progress", done: "done" }, default: :pending, prefix: true
  enum :payment_status, { pending: "pending", partially_paid: "partially_paid", paid: "paid", refunded: "refunded" }, default: :pending, prefix: true

  belongs_to :user, optional: true
  belongs_to :customer, optional: true
  has_many :order_items, dependent: :restrict_with_exception
  has_many :order_item_addons, through: :order_items
  has_many :payments, dependent: :restrict_with_exception
  has_many :order_events, dependent: :restrict_with_exception
  has_one :delivery_address, dependent: :restrict_with_exception, validate: true
  has_one :service_visit, dependent: :restrict_with_exception
  has_many :checklists, dependent: :restrict_with_exception

  validates :subtotal, :tax, :total, :delivery_fee, numericality: { greater_than_or_equal_to: 0 }
  validate :totals_consistent
  validate :payment_status_consistent
  validate :delivery_address_required_for_delivery
  validates_parent_business_for :customer

  scope :recent, -> { order(created_at: :desc) }
  scope :active, -> { where(status: %i[paid in_kitchen ready]) }
  scope :workshop_queue, -> do
    where(status: %i[paid in_kitchen])
      .where.not(kitchen_status: :done)
      .includes(order_items: :order_item_addons)
      .order(Arel.sql("CASE kitchen_status WHEN 'in_progress' THEN 0 ELSE 1 END"), created_at: :asc)
  end
  scope :purchases, -> { where.not(status: %i[draft cancelled refunded]) }
  scope :workshop_completed, -> do
    where(kitchen_status: :done, status: :ready)
      .includes(order_items: :order_item_addons)
      .order(created_at: :desc)
  end

  def paid_amount
    payments.where(status: :succeeded).sum(:amount)
  end

  def balance_due
    (total - paid_amount).round(2)
  end

  def fully_paid?
    paid_amount >= total
  end

  def pending_payment?
    payment_status.in?(%w[pending partially_paid])
  end

  def paid?
    status == "paid"
  end

  # A refund of cash payments that were recorded in a closed shift changes that
  # shift's books after the fact, so it needs owner authorization (see
  # OrderPolicy and CashRegisterLedger).
  def refund_touches_closed_shift?
    cash_payments_refundable.any? { |payment| payment.cash_register&.closed? }
  end

  def cash_payments_refundable
    payments.cash.successful.to_a
  end

  def recalculate_totals!
    items = order_items.reset
    addon_totals = order_item_addons.group(:order_item_id).sum(:price)
    new_subtotal = items.sum do |item|
      ((item.unit_price + addon_totals.fetch(item.id, 0.0)).round(2) * item.quantity).round(2)
    end.round(2)

    update_columns(subtotal: new_subtotal, total: (new_subtotal + tax + delivery_fee).round(2))
  end

  # --- Checklists (researched defaults from Wüst, Doutor-IE, Simplo, Garage360) ---

  def ensure_checklists!
    ensure_checklist!(:intake, intake_checklist_items)
    ensure_checklist!(:pre_delivery, pre_delivery_checklist_items)
  end

  def ensure_checklist!(kind, category_groups)
    return if checklists.exists?(kind: kind)

    cl = checklists.create!(kind: kind)
    position = 1
    category_groups.each do |category, items|
      items.each do |name|
        cl.checklist_items.create!(
          category: category,
          name: name,
          position: position
        )
        position += 1
      end
    end
  end

  def intake_checklist_items
    {
      "Identificação" => [
        "Placa do veículo",
        "Chassi (VIN)",
        "Quilometragem",
        "Nível do combustível",
        "Cor do veículo"
      ],
      "Vistoria Externa" => [
        "Latárias e batidas",
        "Luzes e faróis",
        "Vidros e retrovisores",
        "Pneus e rodas"
      ],
      "Vistoria Interna" => [
        "Banco de rodas, macaco e triângulo",
        "Alarme e trava",
        "Rádio e antena",
        "Itens pessoais do cliente"
      ],
      "Painel e Sistemas" => [
        "Mensagens no painel",
        "Ar-condicionado",
        "Funcionamento da transmissão",
        "Funcionamento da suspensão",
        "Funcionamento dos freios"
      ],
      "Sintomas Relatados" => [
        "Reclamação do cliente (em próprias palavras)",
        "Quando ocorre (frequência/condições)"
      ],
      "Autorização" => [
        "Valor de diagnóstico aprovado",
        "Previsão de conclusão",
        "Forma de pagamento"
      ]
    }
  end

  def pre_delivery_checklist_items
    {
      "Serviço Executado" => [
        "Serviços solicitados concluídos",
        "Peças substituídas presentes"
      ],
      "Teste de Estrada" => [
        "Funcionamento do motor",
        "Funcionamento da transmissão",
        "Freio sem ruídos",
        "Suspensão sem ruídos",
        "Sem vibrações anormais"
      ],
      "Fluidos e Motor" => [
        "Nível do óleo",
        "Nível do refrigerante",
        "Nível do fluido de freio",
        "Sem vazamentos visíveis"
      ],
      "Pneus e Freios" => [
        "Pressão dos pneus",
        "Desgaste dos pneus",
        "Funcionamento do freio de estacionamento"
      ],
      "Exterior" => [
        "Lavagem do veículo",
        "Sem danos novos",
        "Faróis e luzes funcionando",
        "Retrovisores ajustados"
      ],
      "Interior" => [
        "Limpeza interna",
        "Banco de rodas, macaco e triângulo",
        "Itens pessoais do cliente",
        "Rádio e antena funcionando",
        "Alarme e trava funcionando"
      ],
      "Documentação" => [
        "NF-e ou cupom emitido",
        "Antigos devolvidos ao cliente",
        "Garantia documentada"
      ]
    }
  end

  private

  def totals_consistent
    return unless persisted? && total_changed? || subtotal_changed?

    expected = (subtotal + tax + delivery_fee).round(2)
    errors.add(:total, :inconsistent) unless total == expected
  end

  def delivery_address_required_for_delivery
    return unless service_visit?

    errors.add(:delivery_address, :blank) if delivery_address.nil?
  end

  def payment_status_consistent
    return unless payment_status == "paid"
    return unless Current.business
    return if payments.empty?

    errors.add(:payment_status, :inconsistent) if paid_amount < total
  end
end
