# frozen_string_literal: true

module Form
  class MarkdownInput < ApplicationComponent
    def initialize(form, attribute)
      @form = form
      @attribute = attribute
      @field_id = "markdown-input-#{attribute}"
    end
  end
end
