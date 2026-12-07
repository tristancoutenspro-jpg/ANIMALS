module ApplicationHelper
  def render_markdown(text)
    Kramdown::Document.new(text.to_s, input: "GFM", syntax_highlighter: "rouge").to_html
  end
end
