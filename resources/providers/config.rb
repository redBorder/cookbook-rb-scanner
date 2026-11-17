# Cookbook:: rbscanner
# Provider:: config

include Rbscanner::Helper

action :add do
  begin
    scanner_nodes = new_resource.scanner_nodes
    rb_webui = new_resource.rb_webui

    # install package
    dnf_package 'rb-scanner-request' do
      action :install
    end

    # Tools used by the topology scan: snmpwalk for LLDP/CDP neighbors and traceroute for router paths.
    # Optional, the scan skips what is missing, so a failed install must not fail the run.
    %w(net-snmp-utils traceroute).each do |pkg|
      dnf_package pkg do
        ignore_failure true
        action :install
      end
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
      # Holds the SNMP credentials of the scanner sensors, so it is not world readable.
      mode '0600'
      sensitive true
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

action :register do
  begin
    unless node['redborder-scanner']['registered']
      query = {}
      query['ID'] = "redborder-scanner-#{node['hostname']}"
      query['Name'] = 'redborder-scanner'
      query['Address'] = "#{node['ipaddress']}"
      query['Port'] = 443
      json_query = Chef::JSONCompat.to_json(query)

      execute 'Register service in consul' do
        command "curl -X PUT http://localhost:8500/v1/agent/service/register -d '#{json_query}' &>/dev/null"
        action :nothing
      end.run_action(:run)

      node.normal['redborder-scanner']['registered'] = true
    end
    Chef::Log.info('redborder-scanner service has been registered in consul')
  rescue => e
    Chef::Log.error(e.message)
  end
end

action :deregister do
  begin
    if node['redborder-scanner']['registered']
      execute 'Deregister service in consul' do
        command "curl -X PUT http://localhost:8500/v1/agent/service/deregister/redborder-scanner-#{node['hostname']} &>/dev/null"
        action :nothing
      end.run_action(:run)

      node.normal['redborder-scanner']['registered'] = false
    end
    Chef::Log.info('redborder-scanner service has been deregistered from consul')
  rescue => e
    Chef::Log.error(e.message)
  end
end
