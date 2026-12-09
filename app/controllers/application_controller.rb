require "pundit"

class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  layout :layout_for_area
  include Pundit::Authorization
  before_action :configure_permitted_parameters, if: :devise_controller?
  helper_method :home_path_for_vet

  # Pundit: allow-list approach
  # (checked by action name instead of only:/except:, which Rails raises on for
  #  controllers that have no index action, e.g. LoginsController)
  after_action :verify_authorized, unless: -> { action_name == "index" || skip_pundit? }
  after_action :verify_policy_scoped, if: -> { action_name == "index" && !skip_pundit? }

  # Uncomment when you *really understand* Pundit!
  # rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  # def user_not_authorized
  #   flash[:alert] = "You are not authorized to perform this action."
  #   redirect_to(root_path)
  # end

  # Full links (meta tags, emails) use the public domain in production (DOMAIN, e.g. www.vanimals.eu).
  # Without it (development, tests), Rails keeps the address the page was opened with.
  def default_url_options
    ENV["DOMAIN"].present? ? { host: ENV["DOMAIN"] } : {}
  end


  private

  # Clinic staff get the desktop layout; owners keep the mobile-style one.
  def layout_for_area
    controller_path.start_with?("vets/") && vet_signed_in? ? "vet" : "application"
  end

  # Owners' sign-up / account form may set their names. Vets have their own controller.
  def configure_permitted_parameters
    return unless resource_name == :user

    devise_parameter_sanitizer.permit(:sign_up, keys: %i[first_name last_name])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[first_name last_name])
  end

  def home_path_for_vet(vet)
    vet.active_member? ? vets_dashboard_path : vets_onboarding_path
  end

  def after_sign_in_path_for(resource)
    return stored_location_for(resource) || home_path_for_vet(resource) if resource.is_a?(Vet)

    super
  end

  def after_sign_out_path_for(_scope)
    login_path
  end

  def skip_pundit?
    devise_controller? || params[:controller] =~ /(^(rails_)?admin)|(^pages$)/
  end
end
