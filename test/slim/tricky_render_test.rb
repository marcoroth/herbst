# frozen_string_literal: true

require "test_helper"
require "slim"
require "herb/engine"
require "yaml"
require_relative "../support/stub_view"

class Herbst::Slim::TrickyRenderTest < Minitest::Spec
  YAML.load_file(File.join(ConversionHelper::SLIM_FIXTURES, "tricky_templates.yml")).each_with_index do |template, index|
    it "renders template #{index} from #{template["from"]} like Slim" do
      source = template["source"]

      expected = Slim::Template.new(format: :html) { source }.render(StubView.new(source)) { "YIELDED" }
      actual = StubView.new(source).render_erb(Herbst::Slim.to_erb(source))

      assert_equal normalize(expected), normalize(actual.force_encoding(Encoding::UTF_8)), source
    end
  end

  private

  def normalize(html)
    html.gsub(/\s+/, " ").gsub(/>\s+/, ">").gsub(/\s+</, "<").strip
  end
end
