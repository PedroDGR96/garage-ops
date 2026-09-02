require Rails.root.join("lib/tenancy/tenant_rls")

class InstallRlsOnLgpdComplianceTables < ActiveRecord::Migration[8.1]
  def change
    Tenancy::TenantRls.install!(self, :consent_records)
    Tenancy::TenantRls.install!(self, :data_subject_requests)
    Tenancy::TenantRls.install!(self, :privacy_incidents)
  end
end
