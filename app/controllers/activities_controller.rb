class ActivitiesController < ApplicationController
  allow_roles :account_admin, :member

  def index
    @events = current_account.activity_events.includes(:lead).order(id: :desc).limit(200)
  end
end
