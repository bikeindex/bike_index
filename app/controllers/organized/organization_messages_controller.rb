module Organized
  class OrganizationMessagesController < Organized::BaseController
    def create
      organization_message = current_organization.organization_messages
        .new(permitted_parameters.merge(sender: current_user))
      if organization_message.save
        record_user_event(:organization_message, organization: current_organization, bike_id: organization_message.bike_id)
        flash[:success] = translation(:sent)
      else
        flash[:error] = translation(:unable_to_send, errors: organization_message.errors.full_messages.to_sentence)
      end
      redirect_back(fallback_location: RegistrationView.path(organization_message.bike_id, user: current_user, session:))
    end

    private

    def permitted_parameters
      params.require(:organization_message).permit(:bike_id, :message)
    end
  end
end
