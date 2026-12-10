class PixelsController < ApplicationController
  allow_roles :account_admin, :member
  allow_roles :account_admin, only: %i[new create edit update]

  before_action :set_pixel, only: %i[show edit update]

  def index
    @pixels = current_account.pixels.order(:created_at)
  end

  def show
  end

  def new
    @pixel = current_account.pixels.new(enabled_modules: current_account.enabled_modules)
  end

  def create
    @pixel = current_account.pixels.new(pixel_params)

    if @pixel.save
      redirect_to @pixel, notice: "Pixel created. Copy the snippet onto your landing page."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @pixel.update(pixel_params)
      redirect_to @pixel, notice: "Pixel updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_pixel
    @pixel = current_account.pixels.find_by!(public_id: params[:id])
  end

  def pixel_params
    attrs = params.require(:pixel).permit(:name, :allowed_domains, :active, enabled_modules: [])
    attrs[:allowed_domains] = attrs[:allowed_domains].to_s.split(/[\s,]+/) if attrs.key?(:allowed_domains)
    attrs[:enabled_modules] = attrs[:enabled_modules].compact_blank if attrs.key?(:enabled_modules)
    attrs
  end
end
