require 'test_helper'

class TestCommandXCStrings2CSV < Test::Unit::TestCase
  def test_xcstrings2csv_command_help
    assert_nothing_raised do
      require "babelish/commandline"
      Commandline.start(["help", "xcstrings2csv"])
    end
  end

  def test_xcstrings2csv_command_basic_conversion
    output = nil
    assert_nothing_raised do
      Dir.chdir(File.dirname(__FILE__) + "/../../..") do
        original_stdout = $stdout
        $stdout = StringIO.new
        
        require "babelish/commandline"
        
        Commandline.start([
          "xcstrings2csv", 
          "-i", "test/data/test_sample.xcstrings", 
          "-o", "test_command_output.csv"
        ])
        
        output = $stdout.string
        $stdout = original_stdout
      end
    end
    
    assert output.include?("Creating"), "Should show creation message"
    assert output.include?("Done"), "Should show completion message"
    assert File.exist?("test_command_output.csv"), "Should create CSV file"
    
    # Verify CSV content
    csv_content = File.read("test_command_output.csv")
    assert csv_content.include?("Variables"), "Should have Variables header"
    assert csv_content.include?("hello_world"), "Should contain hello_world key"
    assert csv_content.include?("Hello, World!"), "Should contain English translation"
    
    # Clean up
    system("rm -f test_command_output.csv")
  end

  def test_xcstrings2csv_command_with_custom_filename
    output = nil
    assert_nothing_raised do
      Dir.chdir(File.dirname(__FILE__) + "/../../..") do
        original_stdout = $stdout
        $stdout = StringIO.new
        
        require "babelish/commandline"
        
        Commandline.start([
          "xcstrings2csv", 
          "-i", "test/data/test_sample.xcstrings", 
          "-o", "custom_translations.csv"
        ])
        
        output = $stdout.string
        $stdout = original_stdout
      end
    end
    
    assert output.include?("Creating custom_translations.csv"), "Should show custom filename"
    assert File.exist?("custom_translations.csv"), "Should create custom CSV file"
    
    # Clean up
    system("rm -f custom_translations.csv")
  end

  def test_xcstrings2csv_command_dry_run
    # Note: The dry-run feature would need to be implemented in the commandline interface
    # Currently it's only available in the class interface
    converter = Babelish::XCStrings2CSV.new(
      :filenames => ["test/data/test_sample.xcstrings"]
    )
    
    keys, strings = converter.convert(false)  # dry run
    
    assert_instance_of Array, keys
    assert_instance_of Hash, strings
    assert keys.include?("hello_world")
    assert strings.key?("en")
  end

  def test_xcstrings2csv_preserves_all_languages
    output = nil
    assert_nothing_raised do
      Dir.chdir(File.dirname(__FILE__) + "/../../..") do
        original_stdout = $stdout
        $stdout = StringIO.new
        
        require "babelish/commandline"
        
        Commandline.start([
          "xcstrings2csv", 
          "-i", "test/data/test_sample.xcstrings", 
          "-o", "multilang_test.csv"
        ])
        
        output = $stdout.string
        $stdout = original_stdout
      end
    end
    
    assert File.exist?("multilang_test.csv"), "Should create CSV file"
    
    # Verify all languages are preserved
    csv_content = File.read("multilang_test.csv")
    lines = csv_content.split("\n")
    header = lines.first
    
    # Should have columns for all languages in the xcstrings file
    assert header.include?("en"), "Should have English column"
    assert header.include?("fr"), "Should have French column" 
    assert header.include?("es"), "Should have Spanish column"
    
    # Clean up
    system("rm -f multilang_test.csv")
  end
end