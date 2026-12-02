module OslGit
  module Cookbook
    module Helpers
      def git_credential_secrets(databag = node['osl-git']['secrets_databag'], item = node['osl-git']['secrets_item'])
        data_bag_item(
          databag,
          item
        )
      rescue Net::HTTPClientException => e
        databag_item = "#{databag}:#{item}"
        if e.response.code == '404'
          Chef::Log.warn("Could not find databag '#{databag_item}'; falling back to default attributes.")
          node['osl-git']['secrets']
        else
          Chef::Log.fatal("Unable to load databag '#{databag_item}'; exiting. Please fix the databag and try again.")
          raise
        end
      end

      # The server resources use units and cookbooks that only exist on AlmaLinux.
      def osl_git_require_el!(resource, cookbook)
        raise "#{resource} is AlmaLinux only" unless platform_family?('rhel')
        return if run_context.cookbook_collection.key?(cookbook)
        raise "#{resource} needs the #{cookbook} cookbook: add depends '#{cookbook}' to the calling cookbook"
      end
    end
  end
end
Chef::DSL::Recipe.include ::OslGit::Cookbook::Helpers
Chef::Resource.include ::OslGit::Cookbook::Helpers
