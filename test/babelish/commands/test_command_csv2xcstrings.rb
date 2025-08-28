require 'test_helper'

class TestCommandCSV2XCStrings < Test::Unit::TestCase
  def test_csv2xcstrings_command_help
    assert_nothing_raised do
      require "babelish/commandline"
      Commandline.start(["help", "csv2xcstrings"])
    end
  end

  def test_csv2xcstrings_command_basic_conversion
    output = nil
    assert_nothing_raised do
      Dir.chdir(File.dirname(__FILE__) + "/../../..") do
        # Capture STDOUT to check command output
        original_stdout = $stdout
        $stdout = StringIO.new
        
        require "babelish/commandline"
        
        # Run the command
        Commandline.start([
          "csv2xcstrings", 
          "-i", "test/data/test_data.csv", 
          "-L", "English:en"
        ])
        
        output = $stdout.string
        $stdout = original_stdout
      end
    end
    
    assert output.include?("Created"), "Should show creation message"
    assert output.include?(".xcstrings"), "Should mention xcstrings file"
    
    # Clean up
    system("rm -f Localizable.xcstrings")
  end

  def test_csv2xcstrings_command_with_multiple_languages
    output = nil
    assert_nothing_raised do
      Dir.chdir(File.dirname(__FILE__) + "/../../..") do
        original_stdout = $stdout
        $stdout = StringIO.new
        
        require "babelish/commandline"
        
        Commandline.start([
          "csv2xcstrings", 
          "-i", "test/data/test_data_multiple_langs.csv", 
          "-L", "English:en", "French:fr", "German:de", "Spanish:es",
          "-o", "TestApp"
        ])
        
        output = $stdout.string
        $stdout = original_stdout
      end
    end
    
    assert output.include?("Created"), "Should show creation message"
    assert File.exist?("TestApp.xcstrings"), "Should create TestApp.xcstrings"
    
    # Verify content
    content = JSON.parse(File.read("TestApp.xcstrings"))
    assert_equal "1.0", content["version"]
    assert_equal "en", content["sourceLanguage"]
    assert content["strings"].is_a?(Hash)
    
    # Clean up
    system("rm -f TestApp.xcstrings")
  end

  def test_csv2xcstrings_command_with_comments
    output = nil
    assert_nothing_raised do
      Dir.chdir(File.dirname(__FILE__) + "/../../..") do
        original_stdout = $stdout
        $stdout = StringIO.new
        
        require "babelish/commandline"
        
        Commandline.start([
          "csv2xcstrings", 
          "-i", "test/data/test_data_with_comments.csv", 
          "-L", "English:en", "French:fr",
          "-C", "5"  # Comments in column 5
        ])
        
        output = $stdout.string
        $stdout = original_stdout
      end
    end
    
    assert output.include?("Created"), "Should show creation message"
    assert File.exist?("Localizable.xcstrings"), "Should create Localizable.xcstrings"
    
    # Verify comments are included
    content = JSON.parse(File.read("Localizable.xcstrings"))
    has_comment = false
    content["strings"].each do |key, entry|
      if entry["comment"] && !entry["comment"].empty?
        has_comment = true
        break
      end
    end
    assert has_comment, "Should include comments from CSV"
    
    # Clean up
    system("rm -f Localizable.xcstrings")
  end
end