# frozen_string_literal: true

module Home
  class HeadHero < ApplicationComponent
    # @param winter [Boolean] Show the seasonal winter image instead of the default one.
    def initialize(text, call_to_action: {}, image: {}, size: 'xl', winter: false)
      @text = text
      @call_to_action = call_to_action
      @image = image
      @size = size
      @winter = winter
    end

    def image
      return if @image[:url].blank?

      {
        url: view_context.image_url(@image[:url]),
        alt: @image[:alt] || '',
      }
    end

    def css_modifiers
      modifiers = []
      modifiers << "head-hero--#{@size}" if %w[xl l].include? @size
      modifiers << 'head-hero--winter' if @winter
      modifiers.join(' ')
    end

    def js_hook
      'head-hero-image' if @image[:dim_nav_logo].present?
    end
  end
end
