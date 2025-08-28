require 'test_helper'
class TestXCStrings2CSV < Test::Unit::TestCase

  def test_load_strings_with_valid_xcstrings_file
    expected_strings = {
      "hello_world" => "Hello, World!",
      "welcome_message" => "Welcome to our app",
      "goodbye" => "Goodbye"
    }
    expected_comments = {
      "hello_world" => "A greeting message",
      "welcome_message" => "Welcome message for users"
    }

    strings, comments = Babelish::XCStrings2CSV.new.load_strings("test/data/test_sample.xcstrings")
    
    # Test that we get the expected strings for English (source language)
    assert_equal expected_strings["hello_world"], strings["hello_world"]
    assert_equal expected_strings["welcome_message"], strings["welcome_message"]
    assert_equal expected_strings["goodbye"], strings["goodbye"]
    
    # Test that comments are loaded correctly
    assert_equal expected_comments["hello_world"], comments["hello_world"]
    assert_equal expected_comments["welcome_message"], comments["welcome_message"]
  end

  def test_load_strings_with_nonexistent_file
    strings, comments = Babelish::XCStrings2CSV.new.load_strings("nonexistent_file.xcstrings")
    assert_equal({}, strings, "Should return empty hash for nonexistent file")
    assert_equal({}, comments, "Should return empty hash for nonexistent file")
  end

  def test_load_strings_with_invalid_json
    # Create a temporary file with invalid JSON
    invalid_json_file = "test_invalid.xcstrings"
    File.write(invalid_json_file, "{ invalid json }")
    
    begin
      strings, comments = Babelish::XCStrings2CSV.new.load_strings(invalid_json_file)
      assert_equal({}, strings, "Should return empty hash for invalid JSON")
      assert_equal({}, comments, "Should return empty hash for invalid JSON")
    ensure
      File.delete(invalid_json_file) if File.exist?(invalid_json_file)
    end
  end

  def test_extract_language_from_filename
    converter = Babelish::XCStrings2CSV.new
    xcstrings_data = {"sourceLanguage" => "en"}
    
    # Test with basic filename
    lang = converter.send(:extract_language_from_filename, "Localizable.xcstrings", xcstrings_data)
    assert_equal "en", lang
    
    # Test with language-specific filename
    lang = converter.send(:extract_language_from_filename, "Localizable-fr.xcstrings", xcstrings_data)
    assert_equal "fr", lang
  end

  def test_find_translation_for_language
    converter = Babelish::XCStrings2CSV.new
    localizations = {
      "en" => {"stringUnit" => {"value" => "Hello"}},
      "fr" => {"stringUnit" => {"value" => "Bonjour"}},
      "es" => {"stringUnit" => {"value" => "Hola"}}
    }
    
    # Test exact match
    result = converter.send(:find_translation_for_language, localizations, "fr", "en")
    assert_equal "Bonjour", result
    
    # Test fallback to source language
    result = converter.send(:find_translation_for_language, localizations, "de", "en")
    assert_equal "Hello", result
    
    # Test with no matching language
    empty_localizations = {}
    result = converter.send(:find_translation_for_language, empty_localizations, "fr", "en")
    assert_nil result
  end

  def test_convert_xcstrings_to_csv
    converter = Babelish::XCStrings2CSV.new(
      :filenames => ["test/data/test_sample.xcstrings"],
      :csv_filename => "test_xcstrings_output.csv"
    )
    
    converter.convert
    
    # Check that the CSV file was created
    assert File.exist?("test_xcstrings_output.csv"), "CSV file should be created"
    
    # Verify CSV content
    csv_content = File.read("test_xcstrings_output.csv")
    assert csv_content.include?("Variables"), "Should have Variables header"
    assert csv_content.include?("hello_world"), "Should contain hello_world key"
    assert csv_content.include?("Hello, World!"), "Should contain English translation"
    assert csv_content.include?("Bonjour, le monde!"), "Should contain French translation"
    assert csv_content.include?("A greeting message"), "Should contain comments"
    
    # Clean up
    File.delete("test_xcstrings_output.csv") if File.exist?("test_xcstrings_output.csv")
  end

  def test_convert_without_writing_file
    converter = Babelish::XCStrings2CSV.new(
      :filenames => ["test/data/test_sample.xcstrings"]
    )
    
    keys, strings = converter.convert(false)
    
    # Should return arrays/hashes instead of writing file
    assert_instance_of Array, keys
    assert_instance_of Hash, strings
    assert keys.include?("hello_world")
    assert keys.include?("welcome_message")
  end

  def test_initialize
    csv_filename = "test.csv"
    filenames = ["test1.xcstrings", "test2.xcstrings"]
    headers = ["Variables", "English", "French"]
    
    converter = Babelish::XCStrings2CSV.new(
      :csv_filename => csv_filename,
      :headers => headers,
      :filenames => filenames
    )
    
    assert_equal csv_filename, converter.csv_filename
    assert_equal headers, converter.headers
    assert_equal filenames, converter.filenames
  end

  def test_initialize_with_default_values
    converter = Babelish::XCStrings2CSV.new
    assert_not_nil converter.csv_filename
    assert_equal "translations.csv", converter.csv_filename
  end
end