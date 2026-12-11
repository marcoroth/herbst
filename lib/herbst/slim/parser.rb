# frozen_string_literal: true

module Herbst
  module Slim
    class Parser < ::Slim::Parser
      protected

      #: () -> void
      def parse_comment_block
        position = @stacks.last.size
        first = @line.delete_prefix("/").strip.sub(/\A#\s*/, "")
        pending = @lines.dup

        super

        consumed = pending.first(pending.size - @lines.size).map(&:rstrip)
        text = [first, *consumed].join("\n").strip

        @stacks.last.insert(position, [:herbst_comment, text]) unless text.empty?
      end
    end
  end
end
