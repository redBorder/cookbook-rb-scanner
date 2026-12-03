# Cookbook:: rbscanner
# Provider:: config

action :add do
  begin
    scanner_nodes = new_resource.scanner_nodes
    rb_webui = new_resource.rb_webui

    # install package
    dnf_package 'rb-scanner-request' do
      action :install
    end

    directory '/usr/share/redborder-scanner/conf' do
      owner 'root'
      group 'root'
      mode '0700'
      action :create
      recursive true
    end

    link '/etc/redborder-scanner' do
      to '/usr/share/redborder-scanner/conf'
    end

    template '/etc/sysconfig/rb-scanner-request' do
      source 'rb-scanner-request_sv.erb'
      owner 'root'
      group 'root'
      mode '0644'
      retries 2
      cookbook 'rbscanner'
      variables(rb_webui: rb_webui)
      notifies :restart, 'service[redborder-scanner]', :delayed
    end

    template '/usr/share/redborder-scanner/conf/config.json' do
      source 'rb-scanner-request_config.json.erb'
      owner 'root'
      group 'root'
      mode '0644'
      retries 2
      cookbook 'rbscanner'
      variables(scanner_nodes: scanner_nodes)
      notifies :restart, 'service[redborder-scanner]', :delayed
    end

    service 'redborder-scanner' do
      service_name 'redborder-scanner'
      ignore_failure true
      supports status: true, restart: true, enable: true
      action [:start, :enable]
    end

    Chef::Log.info('redborder-scanner has been configured correctly.')
  rescue => e
    Chef::Log.error(e.message)
  end
end

action :remove do
  begin
    service 'redborder-scanner' do
      ignore_failure true
      supports status: true, enable: true
      action [:stop, :disable]
    end

    %w(/etc/redborder-scanner).each do |path|
      directory path do
        recursive true
        action :delete
      end
    end

    # uninstall package
    dnf_package 'redborder-scanner' do
      action :remove
    end

    Chef::Log.info('redborder-scanner has been deleted correctly.')
  rescue => e
    Chef::Log.error(e.message)
  end
end
