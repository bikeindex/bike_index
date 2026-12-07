module API
  module V1
    class UsersController < APIV1Controller
      before_action :bust_cache!, only: [:current]

      def default_serializer_options
        {
          root: false
        }
      end

      def current
        if current_user.present?
          respond_with current_user, serializer: UserSerializer
        else
          respond_with user_present: false
        end
      end

      def send_request
        bike_id = params[:request_bike_id]
        reason = params[:request_reason]
        feedback_type = params[:request_type]
        if current_user.present? && reason.present? && bike_id.present? && feedback_type.present?
          # From a page opened before it was merged into its shop's POS registration. Not a delete, which was meant for
          # the registration that's gone
          merged_into = PosRegistrationMatch.live_merged_into(Bike.unscoped.find_id(bike_id)) unless feedback_type == "bike_delete_request"
          bike = merged_into || Bike.find_id(bike_id)
          if bike.authorized?(current_user)
            feedback = Feedback.new(email: current_user.email, body: reason, title: feedback_type.titleize.to_s, feedback_type: feedback_type)
            feedback.name = (current_user.name.present? && current_user.name) || "no name"
            feedback.feedback_hash = {bike_id: bike.id.to_s}
            if params[:serial_update_serial].present?
              bike.current_stolen_record.update_attribute :tsved_at, nil if bike.current_stolen_record.present?
              feedback.feedback_hash[:new_serial] = params[:serial_update_serial]
              feedback.feedback_hash[:old_serial] = bike.serial_number
              bike.serial_number = params[:serial_update_serial]
              bike.save
              bike.create_normalized_serial_segments
            elsif params[:manufacturer_update_manufacturer].present?
              feedback.feedback_hash[:old_manufacturer] = bike.mnfg_name
              if bike.manufacturer_other.present?
                feedback.feedback_hash[:old_manufacturer] += " (#{bike.manufacturer_other})"
              end
              bike.manufacturer_id = Manufacturer.friendly_find_id(params[:manufacturer_update_manufacturer])
              bike.manufacturer_other = bike.manufacturer&.other? ? params[:manufacturer_update_manufacturer_other] : nil
              if bike.manufacturer_id.present?
                bike.save
                feedback.feedback_hash[:new_manufacturer] = bike.mnfg_name
              end
            elsif feedback_type.match?("bike_recovery")
              recover_bike(bike, feedback)
            end
            feedback.user_id = current_user&.id
            feedback.save
            success = {success: "submitted request"}
            render(json: success) && return
          end
        end
        message = {errors: {not_allowed: "You are not authorized for that bike"}}
        render json: message, status: 403
      end

      def bust_cache!
        response.headers["Cache-Control"] = "no-cache, no-store, max-age=0, must-revalidate"
        response.headers["Pragma"] = "no-cache"
        response.headers["Expires"] = 1.year.ago.to_s
      end

      private

      def recover_bike(bike, feedback)
        return true unless bike.current_stolen_record.present?

        feedback.feedback_hash.merge!(index_helped_recovery: params[:index_helped_recovery],
          can_share_recovery: params[:can_share_recovery])

        bike.current_stolen_record.add_recovery_information(
          params.merge(recovered_description: feedback.body).permit!.to_h
        )
      end
    end
  end
end
