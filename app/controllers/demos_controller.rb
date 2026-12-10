class DemosController < ApplicationController
  allow_unauthenticated_access only: :show

  def index
    @pixels = (current_user.super_admin? ? Pixel.all : current_account.pixels).active.includes(:account).order(:created_at)
  end

  def show
    @pixel = Pixel.active.find_by!(public_id: params[:id])
    @samples = authenticated? ? Lead.with_provider_fixtures.order(:public_id) : Lead.none

    render layout: false
  end
end
