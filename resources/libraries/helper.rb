module Rbscanner
  module Helper
    require 'etc'

    def group_exists?(name)
      !Etc.getgrnam(name).nil?
    rescue ArgumentError
      false
    end
  end
end
