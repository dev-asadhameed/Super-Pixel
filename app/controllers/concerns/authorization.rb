module Authorization
  extend ActiveSupport::Concern

  included do
    helper_method :current_account
  end

  class_methods do
    def allow_roles(*roles, **options)
      before_action(**options) { forbidden unless current_user.role.in?(roles.map(&:to_s)) }
    end
  end

  private

  def current_account
    current_user&.account
  end

  def forbidden
    render plain: "Forbidden", status: :forbidden
  end
end
