class DemosController < ApplicationController
  allow_unauthenticated_access

  def index
    @pixels = Pixel.where(active: true).includes(:account).order(:created_at)
  end

  def show
    @pixel = Pixel.find_by!(public_id: params[:id], active: true)
    @samples = Lead.where(public_id: ProviderFixture.select(:lead_ref)).order(:public_id)

    render layout: false
  end
end
