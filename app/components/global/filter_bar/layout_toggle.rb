# frozen_string_literal: true

module Global
  module FilterBar
    # Switches the results between a list and a grid. Each layout is a link to
    # the results in that layout, so the server renders the chosen one.
    class LayoutToggle < ApplicationComponent
      def initialize(selected:, paths:, css_classes: nil)
        @selected = selected
        @paths = paths
        @css_classes = css_classes
      end

      private

      def layouts
        {list: 'bulletlist', grid: 'tiles'}
      end

      def selected?(layout)
        layout == @selected
      end
    end
  end
end
