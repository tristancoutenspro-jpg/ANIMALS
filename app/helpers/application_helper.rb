module ApplicationHelper
  # Markdown (Paw's answers, owner's messages) to HTML. Sanitized: any HTML or script
  # typed in a message is stripped, only safe formatting tags are kept.
  def render_markdown(text)
    sanitize(Kramdown::Document.new(text.to_s, input: "GFM", syntax_highlighter: "rouge").to_html)
  end

  # The user's profile photo, or the placeholder portrait when they haven't added one.
  # The photo URL changes with each new upload (v=blob id), so the browser never shows an old one.
  def user_avatar_tag(user, **options)
    src = user.photo.attached? ? photo_path_for(user, size: :thumb) : "Portrait_Placeholder.png"
    image_tag src, alt: options.delete(:alt) || "", **options
  end
end
