# frozen_string_literal: true

require "test_helper"
require "haml"
require "herb/engine"
require "yaml"
require_relative "../support/stub_view"

class Herbst::Haml::TrickyRenderTest < Minitest::Spec
  YAML.load_file(File.join(ConversionHelper::FIXTURES, "tricky_templates.yml")).each_with_index do |template, index|
    it "renders template #{index} from #{template["from"]} like Haml" do
      source = template["source"]

      expected = Haml::Template.new { source }.render(StubView.new(source)) { "YIELDED" }
      actual = StubView.new(source).render_erb(Herbst::Haml.to_erb(source))

      assert_equal normalize(expected), normalize(actual.force_encoding(Encoding::UTF_8)), source
    end
  end

  private

  def normalize(html)
    html.gsub(/\s+/, " ").gsub(/>\s+/, ">").gsub(/\s+</, "<").strip
  end
end
