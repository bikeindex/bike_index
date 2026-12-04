# == Schema Information
#
# Table name: bug_report_replies
# Database name: primary
#
#  id               :bigint           not null, primary key
#  body             :text
#  email            :text
#  from_name        :text
#  kind             :integer          default("outbound"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  bug_report_id    :bigint           not null
#  inbound_email_id :bigint
#  message_id       :text
#  notification_id  :bigint
#
# Indexes
#
#  index_bug_report_replies_on_bug_report_id     (bug_report_id)
#  index_bug_report_replies_on_inbound_email_id  (inbound_email_id)
#  index_bug_report_replies_on_message_id        (message_id)
#  index_bug_report_replies_on_notification_id   (notification_id)
#
# Foreign Keys
#
#  fk_rails_...  (bug_report_id => bug_reports.id)
#  fk_rails_...  (inbound_email_id => action_mailbox_inbound_emails.id) ON DELETE => nullify
#

# email is the sender's either way - an outbound reply's notification records who sent it
class BugReportReply < ApplicationRecord
  KIND_ENUM = {outbound: 0, inbound: 1}.freeze

  enum :kind, KIND_ENUM

  belongs_to :bug_report, touch: true
  belongs_to :notification
  belongs_to :inbound_email, class_name: "ActionMailbox::InboundEmail"

  has_many_attached :images

  before_validation :set_calculated_attributes

  def body_stripped
    @body_stripped ||= Binxtils::InputNormalizer.plain_text(body)
  end

  private

  def set_calculated_attributes
    self.email = EmailNormalizer.normalize(email)
  end
end
