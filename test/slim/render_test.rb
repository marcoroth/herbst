# frozen_string_literal: true

require "test_helper"
require "slim"

class Herbst::Slim::RenderTest < Minitest::Spec
  include ConversionHelper

  class Scope
    def title = "Herbst <3"
    def name = "<World>"
    def extra = "y"
    def role = :a
    def url = "/path?a=1&b=2"
    def raw_html = "<em>raw</em>"
    def admin? = false
    def user? = true
    def items = ["one", "<two>"]
    def risky = raise("boom & bust")
  end

  class ValueScope
    attr_reader :values, :value

    def initialize(value)
      @value = value
      @values = value
    end

    def shift_value = values.shift
  end

  it "renders page.slim like Slim" do
    source = File.read(File.join(SLIM_FIXTURES, "page.slim"))

    expected = Slim::Template.new(format: :html) { source }.render(Scope.new)
    actual = Scope.new.instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src)

    assert_equal without_block_whitespace(expected), without_block_whitespace(actual.force_encoding(Encoding::UTF_8))
  end

  [nil, false, true, "", "a<b"].each do |value|
    it "renders dynamic attributes like Slim for #{value.inspect}" do
      assert_renders_like_slim("p.a title=value id=value href=@value data-b=value", value)
    end
  end

  ["html", "5", "1.1", "strict", "transitional", "frameset", "basic", "mobile", "svg", "xml", "xml ISO-8859-1"].each do |type|
    it "renders `doctype #{type}` like Slim" do
      source = "doctype #{type}"

      assert_equal Slim::Template.new { source }.render, Object.new.instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src).strip
    end
  end

  it "renders raw dynamic attributes escaped, since Herb escapes all attribute output" do
    source = "p title==value"

    assert_equal %(<p title="a<b"></p>), Slim::Template.new(format: :html) { source }.render(ValueScope.new("a<b"))
    assert_equal %(<p title="a&lt;b"></p>), ValueScope.new("a<b").instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src)
  end

  [
    "p class=value", ".a class=value", ".a.b class=value class=value", "p class=value class=\"z\"", "p class=value class=value",
    "p class=\"\#{value}\"", ".a class=\"\#{value}\"", "p class=\"b \#{value}\"", "p class=\"\#{value}\" class=value", "p class=[value, \"c\"]",
    "p class=value id=\"a\"", "p class=nil", ".a class=\"\""
  ].each do |source|
    it "renders `#{source}` like Slim" do
      [nil, false, true, "", "x", "a<b", [], ["a", nil, ""], [["b"], "c"]].each do |value|
        assert_renders_like_slim(source, value)
      end
    end
  end

  it "renders class code that starts like an Array literal but isn't one like Slim" do
    [nil, "x", ["a", nil]].each { |value| assert_renders_like_slim(%(p class=[value, "c"].flatten.compact.join(" ")), value) }
  end

  ["p class=(\"a&b\")", "p class==(\"a&b\")", "p.c class==(\"a&b\")", "p.c class=(\"a&b\")"].each do |source|
    it "renders the static class `#{source}` like Slim" do
      assert_renders_like_slim(source, nil)
    end
  end

  [
    "p data=value", "p aria=value", "p data=value class=value", "p data=value class=[value, nil]", ".a data=value class=value", "p data=value title=value",
    "p aria=value class=value", "p data={a: value}", "p data={a: {b: value}}", "p aria={a: value}", "p data={b: value, a: value}", "p data={b: value} id=\"a\"",
    "p data={a: value} class=[value, nil]", "p data={a: nil}", "p data={a: false}", "p data={a: true}", "p data=value class=\"\#{value}\"", "p data=value class=\"\""
  ].each do |source|
    it "renders `#{source}` like Slim" do
      [nil, false, true, "", "x", "a<b", ["a", nil], { z: 1, a: "<" }, { a_b: { c: nil } }].each do |value|
        assert_renders_like_slim(source, value)
      end
    end
  end

  it "renders raw data hashes like Slim" do
    [{ a: "<b>" }, { a: { b_c: "&" } }, true, nil].each { |value| assert_renders_like_slim("p data==value", value) }
  end

  it "renders static classes next to a data attribute like Slim" do
    [nil, "x", { a: 1 }].each do |value|
      assert_renders_like_slim(%(p data=value class=["a", nil]), value)
      assert_renders_like_slim(%(p data=value class=["a", ""] class=nil), value)
    end
  end

  it "renders a runtime data hash before explicit data attributes, where Slim sorts them together" do
    source = %(p data=value data-b="x")

    assert_equal %(<p data-a="1" data-b="x" data-c="2"></p>), Slim::Template.new(format: :html) { source }.render(ValueScope.new({ a: 1, c: 2 }))
    assert_equal %(<p data-a="1" data-c="2" data-b="x"></p>), ValueScope.new({ a: 1, c: 2 }).instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src)
  end

  ["input disabled=value", "input disabled=value type=\"a\"", "button disabled=value checked=value x", "input checked=true disabled=value", "input checked=true class=value"].each do |source|
    it "renders `#{source}` like Slim" do
      [nil, false, true, "", "x"].each { |value| assert_renders_like_slim(source, value) }
    end
  end

  ["p title=(value)", "p id=value class=value", "p title=1", "p data={a: 1}", "p data=\"x\" class=[value, nil]", "p = value", "p == value", "p Hi \#{value}"].each do |source|
    it "renders `#{source}` like Slim" do
      [nil, false, true, "", "x", "a<b", ["a", nil], { z: 1 }].each { |value| assert_renders_like_slim(source, value) }
    end
  end

  ["/ note\np x", "p\n  / note\n  span a\n  / note\n  span b", "/\n  a\n  b\np x", "span a\n/ note\nspan b"].each do |source|
    it "renders `#{source}` like Slim" do
      assert_renders_like_slim(source, nil)
    end
  end

  [
    "- result = if value\n- elsif value == false\n  - \"false\"\n- else\n  - \"other\"\n= result",
    "- title = case value\n- when \"x\"\n  - \"X\"\n- when nil\n  - \"nil\"\n= title",
    "- title = case value\n- when \"x\" then \"X\"\n- else \"other\"\n= title",
    "- title = if value then \"yes\"\n- else \"no\"\n= title"
  ].each do |source|
    it "renders `#{source}` like Slim" do
      [nil, false, true, "x"].each { |value| assert_renders_like_slim(source, value) }
    end
  end

  [
    "div *value", "div.a *value class=\"c\"", "div *value title=\"x\#{1}\"", "div *value data-q=1", "input *value checked=true",
    "div *value class=value", "div *value *{id: \"z\"}", "div *value data={b: 1}", "a *value href=\"/\" Hi"
  ].each do |source|
    it "renders the splat `#{source}` like Slim" do
      [{}, { class: "b" }, { "data" => { a: nil, b_c: "<" } }, { title: nil, hidden: true, class: ["x", "y"] }, { aria: "a&b" }].each do |value|
        assert_renders_like_slim(source, value)
      end
    end
  end

  it "raises like Slim when a splat repeats an attribute" do
    source = %(div id="x" *value)

    assert_raises(RuntimeError) { Slim::Template.new(format: :html) { source }.render(ValueScope.new({ id: 1 })) }
    assert_raises(RuntimeError) { ValueScope.new({ id: 1 }).instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src) }
  end

  ["IMG/", "img src=value", "p\n  SPAN a\n  | x", "p\n  BR/\n  | x", "div title=\"IMG\": SPAN x"].each do |source|
    it "renders the tag `#{source}` like Slim" do
      assert_renders_like_slim(source, "a<b")
    end
  end

  it "evaluates attribute code once like Slim" do
    ["p title=values.shift", "p title=shift_value"].each do |source|
      expected = Slim::Template.new(format: :html) { source }.render(ValueScope.new([nil, "b"]))
      actual = ValueScope.new([nil, "b"]).instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src)

      assert_equal expected, actual
    end
  end

  ["= if value then \"a\" else \"b\"", "= unless value then \"a\"", "= if value"].each do |source|
    it "renders the output `#{source}` like Slim" do
      [nil, false, true, "x"].each { |value| assert_renders_like_slim(source, value) }
    end
  end

  private

  def assert_renders_like_slim(source, value)
    expected = Slim::Template.new(format: :html) { source }.render(ValueScope.new(value))
    actual = ValueScope.new(value).instance_eval(Herb::Engine.new(Herbst::Slim.to_erb(source), escape: true).src)

    assert_equal expected, actual.force_encoding(Encoding::UTF_8)
  end

  def without_block_whitespace(html)
    parts = html.split(/(<[^>]*>)/)

    parts.each_with_index.map do |part, index|
      next part if part.start_with?("<")

      part = part.sub(/\A\s+/, "") if index.positive? && block_tag?(parts[index - 1])
      block_tag?(parts[index + 1]) ? part.sub(/\s+\z/, "") : part
    end.join
  end

  def block_tag?(tag)
    return false unless tag

    name = tag[%r{\A</?([a-zA-Z][\w-]*)}, 1]
    tag.start_with?("<!DOCTYPE") || (name && !Herb::HTML::Elements::INLINE_ELEMENTS.include?(name.downcase))
  end
end
