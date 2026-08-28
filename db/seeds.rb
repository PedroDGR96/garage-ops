# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
business = Business.find_or_create_by!(name: "Oficina") do |record|
  record.currency = "BRL"
  record.timezone = "America/Sao_Paulo"
  record.active = true
end

Tenancy.with_business(business) do
  owner_password = ENV.fetch("OWNER_PASSWORD", "password123")

  {
    "owner@garage.local" => { name: "Oficina Owner", role: "owner" },
    "cashier@garage.local" => { name: "Caixa", role: "cashier" },
    "workshop@garage.local" => { name: "Mecânico", role: "workshop" },
    "admin@garage.local" => { name: "Oficina Admin", role: "admin" }
  }.each do |email, attributes|
    user = User.find_or_initialize_by(email: email)
    user.name = attributes[:name]
    user.role = attributes[:role]
    if user.encrypted_password.blank?
      user.password = owner_password
      user.password_confirmation = owner_password
    end
    user.save!
  end

  owner = User.find_by!(email: "owner@garage.local")
  workshop = User.find_by!(email: "workshop@garage.local")

  # ---- Demo customers (fictional names) ----
  customer_defs = [
    { name: "Ricardo Almeida", phone: "11988880101" },
    { name: "Fernanda Castro", phone: "11988880102" },
    { name: "Paulo Mendes", phone: "11988880103" }
  ]

  customers = customer_defs.map do |attrs|
    Customer.find_or_create_by!(name: attrs[:name]) do |c|
      c.phone = attrs[:phone]
    end
  end

  # ---- Catalog: categories + products (services & parts) ----
  category_items = {
    "Serviços" => [
      { name: "Troca de óleo", price: 120.0 },
      { name: "Alinhamento e balanceamento", price: 180.0 },
      { name: "Revisão completa", price: 350.0 }
    ],
    "Peças" => [
      { name: "Filtro de óleo", price: 45.0 },
      { name: "Pastilha de freio (jogo)", price: 160.0 },
      { name: "Vela de ignição (kit)", price: 90.0 }
    ]
  }

  category_items.each_with_index do |(cat_name, products), cidx|
    category = Category.find_or_create_by!(name: cat_name) do |c|
      c.position = cidx
    end
    products.each_with_index do |pdef, pidx|
      Product.find_or_create_by!(name: pdef[:name]) do |p|
        p.category = category
        p.description = "#{pdef[:name]} (demo)"
        p.price = pdef[:price]
        p.status = "available"
        p.position = pidx
      end
    end
  end

  # ---- Work orders (service_visit) + local parts orders ----
  oil = Product.find_by!(name: "Troca de óleo")
  filter = Product.find_by!(name: "Filtro de óleo")
  align = Product.find_by!(name: "Alinhamento e balanceamento")
  brake = Product.find_by!(name: "Pastilha de freio (jogo)")

  def build_order_item(order, product, quantity: 1)
    order.order_items.find_or_create_by!(product_name: product.name) do |oi|
      oi.product = product
      oi.quantity = quantity
      oi.unit_price = product.price
    end
  end

  # Work order 1: in service intake (delivery_address must exist before save)
  wo1 = Order.find_or_initialize_by(order_type: "service_visit", status: "open", customer: customers[0])
  if wo1.new_record?
    wo1.user = workshop
    wo1.delivery_fee = 5.0
    wo1.build_delivery_address(street: "Av. das Oficinas", number: "100", neighborhood: "Industrial", city: "São Paulo", state: "SP")
    wo1.save!
  end
  build_order_item(wo1, oil)
  build_order_item(wo1, filter)
  wo1.ensure_checklists!

  # Work order 2: completed-looking
  wo2 = Order.find_or_initialize_by(order_type: "service_visit", status: "open", customer: customers[1])
  if wo2.new_record?
    wo2.user = workshop
    wo2.delivery_fee = 5.0
    wo2.build_delivery_address(street: "Av. das Oficinas", number: "200", neighborhood: "Industrial", city: "São Paulo", state: "SP")
    wo2.save!
  end
  build_order_item(wo2, align)
  build_order_item(wo2, brake)
  wo2.ensure_checklists!

  # Local parts sale
  lo = Order.find_or_initialize_by(order_type: "local", status: "open", customer: customers[2])
  if lo.new_record?
    lo.user = owner
    lo.delivery_fee = 0.0
    lo.save!
  end
  build_order_item(lo, brake, quantity: 2)

  puts "Garage demo data ready: #{customers.size} customers, #{Product.count} products, #{Order.count} orders, #{Checklist.count} checklists."
end
