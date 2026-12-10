class TenantController < ApplicationController
  allow_roles :account_admin, :member

  private

  def paginate(scope)
    Page.new(scope, params[:page])
  end
end
