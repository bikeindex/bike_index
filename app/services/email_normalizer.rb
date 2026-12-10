module EmailNormalizer
  extend Functionable

  GMAIL_DOMAINS = %w[gmail.com googlemail.com].freeze

  def normalize(email = nil)
    Binxtils::InputNormalizer.string(email)&.downcase
  end

  # The inbox an address delivers to, for comparing rather than storing. Gmail ignores dots and treats
  # googlemail.com as gmail.com
  def mailbox(email = nil)
    local, domain = normalize(email)&.split("@", 2)
    gmail = GMAIL_DOMAINS.include?(domain)
    name = local.to_s.sub(/\+.*/, "")
    name = name.delete(".") if gmail
    return nil if name.blank? || domain.blank?

    "#{name}@#{gmail ? GMAIL_DOMAINS.first : domain}"
  end

  def obfuscate(email = nil)
    return nil unless email.present?

    email.sub(/\A(..?)(.*)?@(.)(.*)(..)\z/) {
      $1 + "*" * $2.length + "@" + $3 + "*" * $4.length + $5
    }
  end
end
