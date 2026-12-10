class TenantController < ApplicationController
  PAGE_SIZE = 200

  allow_roles :account_admin, :member
end
