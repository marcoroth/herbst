# frozen_string_literal: true

class StubView
  NON_CONVERSIONS = /\Ato_(?!s\z|str\z)/

  def self.const_missing(_name) = new

  def initialize(source = "")
    source.scan(/@(\w+)/).flatten.uniq.each { |name| instance_variable_set("@#{name}", self.class.new) }
  end

  def method_missing(name, *_arguments, **_options, &block)
    return super if name.to_s.match?(NON_CONVERSIONS)

    block ? block.call(*Array.new([block.arity, 0].max) { self.class.new }) && "" : self.class.new
  end

  def respond_to_missing?(name, _include_private = false) = !name.to_s.match?(NON_CONVERSIONS)

  def to_s = "S"

  def to_str = "S"

  def inspect = "S"

  def each(&) = yield(self.class.new)

  def map = [yield(self.class.new)]

  def each_with_index = yield(self.class.new, 0)

  def render_erb(erb)
    instance_eval("def __render_erb; #{Herb::Engine.new(erb, escape: true).src}; end", __FILE__, __LINE__)
    __render_erb { "YIELDED" }
  end
end
