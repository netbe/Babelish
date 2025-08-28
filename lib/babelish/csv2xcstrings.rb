require 'json'
require_relative 'csv2base'

module Babelish
  class CSV2XCStrings < Csv2Base
    attr_accessor :languages

    def language_filepaths(language)
      require 'pathname'
      filepaths = []
      if language.regions.empty?
        filepaths << Pathname.new(@output_dir) + "#{output_basename}.#{extension}"
      else
        language.regions.each do |region|
          filepaths << Pathname.new(@output_dir) + "#{output_basename}.#{extension}"
        end
      end
      filepaths
    end

    def extension
      "xcstrings"
    end

    def output_basename
      @output_basename || 'Localizable'
    end

    def write_content
      info = "List of created files:\n"
      count = 0
      
      file_path = @ignore_lang_path ? default_filepath : Pathname.new(@output_dir) + "#{output_basename}.#{extension}"
      file = create_file_from_path(file_path)
      
      xcstrings_data = {
        "sourceLanguage" => determine_source_language,
        "strings" => {},
        "version" => "1.0"
      }
      
      keys.each do |key|
        next if key.nil? || key.empty?
        
        string_entry = {
          "extractionState" => "manual"
        }
        
        if @comments[key] && !@comments[key].empty?
          string_entry["comment"] = @comments[key]
        end
        
        localizations = {}
        @languages.each do |language|
          next if language.nil? || language.content.nil?
          
          value = language.content[key]
          next if value.nil? || value.empty?
          
          if language.regions && !language.regions.empty?
            language.regions.each do |region|
              lang_code = "#{language.code}-#{region}"
              next if lang_code.nil?
              
              localizations[lang_code] = {
                "stringUnit" => {
                  "state" => "translated",
                  "value" => value
                }
              }
            end
          else
            lang_code = language.code
            next if lang_code.nil?
            
            localizations[lang_code] = {
              "stringUnit" => {
                "state" => "translated", 
                "value" => value
              }
            }
          end
        end
        
        string_entry["localizations"] = localizations unless localizations.empty?
        xcstrings_data["strings"][key] = string_entry unless localizations.empty?
      end
      
      file.write(JSON.pretty_generate(xcstrings_data))
      info += "- #{File.absolute_path(file)}\n"
      count += 1
      file.close
      
      info = "Created #{count} files.\n" + info
      return info
    end
    
    private
    
    def determine_source_language
      source_lang = 'en'
      
      @languages.each do |language|
        next if language.nil?
        
        if language.regions.any? { |code| code == 'en' || code.start_with?('en-') }
          source_lang = 'en'
          break
        elsif language.code == 'en' || language.code&.start_with?('en-')
          source_lang = 'en'
          break
        end
      end
      
      if source_lang == 'en' && !@languages.any? { |lang| lang&.code == 'en' || lang&.regions&.include?('en') }
        first_lang = @languages.find { |lang| !lang.nil? && !lang.regions.empty? }
        source_lang = first_lang&.regions&.first || first_lang&.code || 'en'
      end
      
      source_lang
    end
    
    def hash_to_output(content = {})
      ""
    end
  end
end