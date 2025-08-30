require 'json'
require 'set'
require_relative 'base2csv'

module Babelish
  class XCStrings2CSV < Base2Csv
    attr_accessor :csv_filename, :headers, :filenames, :default_lang

    def initialize(args = {:filenames => []})
      super(args)
    end

    # Load all strings of a given file
    def load_strings(xcstrings_filename)
      strings = {}
      comments = {}
      
      begin
        file_content = File.read(xcstrings_filename)
        xcstrings_data = JSON.parse(file_content)
        
        lang_code = extract_language_from_filename(xcstrings_filename, xcstrings_data)
        
        xcstrings_data["strings"]&.each do |key, entry|
          comments[key] = entry["comment"] if entry["comment"]
          
          localizations = entry["localizations"] || {}
          
          translation = find_translation_for_language(localizations, lang_code, xcstrings_data["sourceLanguage"])
          
          if translation
            strings[key] = translation
          end
        end
        
      rescue JSON::ParserError => e
        puts "Error parsing xcstrings file #{xcstrings_filename}: #{e.message}"
        return [{}, {}]
      rescue => e
        puts "Error reading xcstrings file #{xcstrings_filename}: #{e.message}"
        return [{}, {}]
      end
      
      [strings, comments]
    end
    
    private
    
    def extract_language_from_filename(filename, xcstrings_data)
      source_language = xcstrings_data["sourceLanguage"] || "en"
      
      basename = File.basename(filename, ".xcstrings")
      if basename.include?("-")
        potential_lang = basename.split("-").last
        return potential_lang if potential_lang.length == 2 || potential_lang.include?("_")
      end
      
      source_language
    end
    
    def find_translation_for_language(localizations, target_lang, source_lang)
      if localizations[target_lang]&.dig("stringUnit", "value")
        return localizations[target_lang]["stringUnit"]["value"]
      end
      
      base_lang = target_lang.split("-").first
      if localizations[base_lang]&.dig("stringUnit", "value")
        return localizations[base_lang]["stringUnit"]["value"]
      end
      
      localizations.each do |lang_code, localization|
        if lang_code.start_with?(base_lang + "-") && localization.dig("stringUnit", "value")
          return localization["stringUnit"]["value"]
        end
      end
      
      if localizations[source_lang]&.dig("stringUnit", "value")
        return localizations[source_lang]["stringUnit"]["value"]
      end
      
      localizations.each do |lang_code, localization|
        value = localization.dig("stringUnit", "value")
        return value if value
      end
      
      nil
    end
    
    public
    def convert(write_to_file = true)
      all_strings = {}
      all_keys = Set.new
      all_comments = {}
      all_languages = Set.new
      
      @filenames.each do |fname|
        begin
          file_content = File.read(fname)
          xcstrings_data = JSON.parse(file_content)
          
          xcstrings_data["strings"]&.each do |key, entry|
            all_keys.add(key)
            all_comments[key] = entry["comment"] if entry["comment"]
            
            entry["localizations"]&.each do |lang_code, localization|
              all_languages.add(lang_code)
            end
          end
        rescue => e
          puts "Error processing #{fname}: #{e.message}"
          next
        end
      end
      
      all_languages.each do |lang_code|
        lang_strings = {}
        
        @filenames.each do |fname|
          begin
            file_content = File.read(fname)
            xcstrings_data = JSON.parse(file_content)
            
            xcstrings_data["strings"]&.each do |key, entry|
              localizations = entry["localizations"] || {}
              translation = find_translation_for_language(localizations, lang_code, xcstrings_data["sourceLanguage"])
              lang_strings[key] = translation if translation
            end
          rescue => e
            next
          end
        end
        
        all_strings[lang_code] = lang_strings
      end
      
      if write_to_file
        puts "Creating #{@csv_filename}"
        create_csv_file_for_xcstrings(all_keys.to_a, all_strings, all_comments, all_languages.to_a)
      else
        return all_keys.to_a, all_strings
      end
    end
    
    def create_csv_file_for_xcstrings(keys, strings, comments, languages)
      require 'csv'
      
      raise "csv_filename must not be nil" unless @csv_filename
      
      headers = ["Variables"]
      languages.sort.each { |lang| headers << lang }
      headers << "Comments" if !comments.nil? && !comments.empty?
      
      CSV.open(@csv_filename, "wb") do |csv|
        csv << headers
        
        keys.each do |key|
          line = [key]
          
          languages.sort.each do |lang|
            value = strings[lang] ? strings[lang][key] : ""
            line << (value || "")
          end
          
          line << comments[key] if comments && comments[key]
          csv << line
        end
        
        puts "Done"
      end
    end
  end
end