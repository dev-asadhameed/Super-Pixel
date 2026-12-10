class TenantController < ApplicationController
  allow_roles :account_admin, :member
end
