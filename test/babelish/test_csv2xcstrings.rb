require 'test_helper'
class TestCSV2XCStrings < Test::Unit::TestCase

  def test_converting_csv_to_xcstrings
    csv_file = "test/data/test_data.csv"
    converter = Babelish::CSV2XCStrings.new(csv_file, 'English' => [:en])
    converter.convert
    assert File.exist?("Localizable.xcstrings"), "the output file does not exist"
    
    # Verify the JSON structure
    content = File.read("Localizable.xcstrings")
    json_data = JSON.parse(content)
    
    assert_equal "1.0", json_data["version"]
    assert_equal "en", json_data["sourceLanguage"]
    assert json_data["strings"].is_a?(Hash), "strings should be a hash"
    
    # Clean up
    system("rm -f Localizable.xcstrings")
  end

  def test_converting_csv_to_xcstrings_multiple_languages
    csv_file = "test/data/test_data_multiple_langs.csv"
    converter = Babelish::CSV2XCStrings.new(csv_file,
      {'English' => [:en], "French" => "fr", "German" => "de", "Spanish" => "es"})
    converter.convert
    
    assert File.exist?("Localizable.xcstrings"), "the output file does not exist"
    
    # Verify the JSON structure and content
    content = File.read("Localizable.xcstrings")
    json_data = JSON.parse(content)
    
    assert_equal "1.0", json_data["version"]
    assert_equal "en", json_data["sourceLanguage"]
    
    # Check that all languages are included
    first_string_key = json_data["strings"].keys.first
    localizations = json_data["strings"][first_string_key]["localizations"]
    
    assert localizations.key?("en"), "Should have English localization"
    assert localizations.key?("fr"), "Should have French localization"
    assert localizations.key?("de"), "Should have German localization"
    assert localizations.key?("es"), "Should have Spanish localization"
    
    # Verify structure of localization entries
    assert_equal "translated", localizations["en"]["stringUnit"]["state"]
    assert localizations["en"]["stringUnit"]["value"].is_a?(String)
    
    # Clean up
    system("rm -f Localizable.xcstrings")
  end

  def test_converting_csv_with_comments_to_xcstrings
    csv_file = "test/data/test_data_with_comments.csv"
    converter = Babelish::CSV2XCStrings.new(csv_file,
      {"English" => "en", "French" => "fr"},
      :comments_column => 5)
    converter.convert
    
    assert File.exist?("Localizable.xcstrings"), "the output file does not exist"
    
    # Verify comments are included
    content = File.read("Localizable.xcstrings")
    json_data = JSON.parse(content)
    
    # Check for comments in the strings
    strings = json_data["strings"]
    has_comment = false
    strings.each do |key, entry|
      if entry["comment"] && !entry["comment"].empty?
        has_comment = true
        break
      end
    end
    assert has_comment, "Should include comments from CSV"
    
    # Clean up
    system("rm -f Localizable.xcstrings")
  end

  def test_converting_csv_to_xcstrings_with_output_basename
    csv_file = "test/data/test_data.csv"
    converter = Babelish::CSV2XCStrings.new(csv_file,
      {'English' => [:en]},
      :output_basename => 'MyApp')
    converter.convert
    
    assert File.exist?("MyApp.xcstrings"), "the output file with custom basename does not exist"
    
    # Clean up
    system("rm -f MyApp.xcstrings")
  end

  def test_converting_csv_to_xcstrings_with_ignore_lang_path
    csv_file = "test/data/test_data.csv"
    converter = Babelish::CSV2XCStrings.new(csv_file,
      {'English' => [:en]},
      :ignore_lang_path => true)
    converter.convert
    
    assert File.exist?("Localizable.xcstrings"), "the output file does not exist"
    
    # Clean up
    system("rm -f Localizable.xcstrings")
  end

  def test_language_filepaths
    converter = Babelish::CSV2XCStrings.new("dummy.csv", {'English' => [:en]})
    language = double_language('en', ['en'])
    
    filepaths = converter.language_filepaths(language)
    assert filepaths.length > 0
    assert filepaths.first.to_s.end_with?("Localizable.xcstrings")
  end

  def test_extension
    converter = Babelish::CSV2XCStrings.new("dummy.csv", {'English' => [:en]})
    assert_equal "xcstrings", converter.extension
  end

  def test_output_basename_default
    converter = Babelish::CSV2XCStrings.new("dummy.csv", {'English' => [:en]})
    assert_equal "Localizable", converter.output_basename
  end

  def test_output_basename_custom
    converter = Babelish::CSV2XCStrings.new("dummy.csv", {'English' => [:en]}, :output_basename => 'MyApp')
    assert_equal "MyApp", converter.output_basename
  end

  def test_hash_to_output_not_used
    converter = Babelish::CSV2XCStrings.new("dummy.csv", {'English' => [:en]})
    result = converter.send(:hash_to_output, {"key" => "value"})
    assert_equal "", result, "hash_to_output should return empty string for xcstrings"
  end

  private

  # Helper method to create a mock language object
  def double_language(code, regions)
    language = Object.new
    language.define_singleton_method(:code) { code }
    language.define_singleton_method(:regions) { regions }
    language.define_singleton_method(:content) { {} }
    language
  end
end