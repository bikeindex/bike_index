# frozen_string_literal: true

# Translates a Blog's body to and from UI::Forms::TextEditor, which reads and writes HTML. The body
# stays markdown-or-HTML, rendered through Kramdown, so the legacy form and every existing post keep working.
module BlogEditorBody
  extend Functionable

  ATTACHMENT_TAG = ActionText::Attachment.tag_name

  # The markup Lexxy keeps, each tag's attributes matched against the values it keeps. It drops
  # anything else (iframes, classes, styles, link targets), and saving writes that loss to the body
  EDITOR_MARKUP = {
    "a" => {"href" => String, "title" => String},
    "img" => {"src" => String, "alt" => String, "class" => "post-image"},
    "li" => {"value" => String},
    "pre" => {"data-language" => String, "data-highlight-language" => String},
    "mark" => {"style" => /\A((background-)?color: var\(--highlight(-bg)?-\d+\);\s*)+\z/},
    "figure" => {"class" => "lexxy-content__table-wrapper"},
    "th" => {"class" => "lexxy-content__table-cell--header"},
    **%w[p br h1 h2 h3 h4 h5 h6 strong b em i u s del code ul ol blockquote hr sub sup table thead tbody tr td]
      .index_with({})
  }.freeze

  # Lexxy would show markdown as literal text
  def to_editor(body) = Kramdown::Document.new(body.to_s, auto_ids: false).to_html

  def editable?(body)
    Nokogiri::HTML5.fragment(to_editor(body)).css("*").all? do |node|
      attributes = EDITOR_MARKUP[node.name]
      attributes && node.attribute_nodes.all? { attributes[it.name] === it.value }
    end
  end

  # An image the editor uploaded becomes one of the blog's public images, so it's in the image list
  # and can be the primary image. Anything else Lexxy writes is already HTML a post can hold.
  def from_editor(blog, html)
    return html unless html.to_s.include?("<#{ATTACHMENT_TAG}")

    fragment = Nokogiri::HTML5.fragment(html)
    fragment.css(ATTACHMENT_TAG).each { |node| node.replace(figure(blog, node, fragment.document)) }
    fragment.to_html
  end

  #
  # private below here
  #

  # A figure because Kramdown reads a bare <img> as the start of a paragraph, and escapes the HTML
  # after it. Lexxy reads an existing <img>'s alt into alt, and only the caption field into caption
  def figure(blog, attachment, document)
    alt = attachment["caption"].presence || attachment["alt"].to_s
    document.create_element("figure") { it << document.create_element("img", class: "post-image", src: image_url(blog, attachment), alt:) }
  end

  # An image already in the body comes back with no sgid, just the url it had
  def image_url(blog, attachment)
    blob = GlobalID::Locator.locate_signed(attachment["sgid"], for: ActionText::Attachable::LOCATOR_NAME)
    return attachment["url"] unless blob.is_a?(ActiveStorage::Blob)

    public_image_for(blog, blob).image_url
  end

  def public_image_for(blog, blob)
    blog.public_images.joins(:file_attachment).find_by(active_storage_attachments: {blob_id: blob.id}) ||
      blog.public_images.create!(file: blob)
  end

  conceal :figure, :image_url, :public_image_for
end
