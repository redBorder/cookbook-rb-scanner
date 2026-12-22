# Cookbook:: rbscanner
# Provider:: config
#
# Installs the rb-scanner engine (package redborder-scanner). It has no
# daemon: redborder-webui runs it on the managers and, through
# redborder-satellite (custom commands scanner_start/scanner_cancel, see
# cookbook-rb-hub-satellite), on the client proxies that have scanner sensors.
# It replaces the nmap based rb-scanner-request poller and its
# redborder-scanner service, which are removed.

include Rbscanner::Helper

action :add do
  begin
    # old engine (nmap + poller service)
    service 'redborder-scanner' do
      ignore_failure true
      supports status: true, enable: true
      action [:stop, :disable]
      only_if { ::File.exist?('/usr/lib/systemd/system/redborder-scanner.service') }
    end

    dnf_package 'rb-scanner-request' do
      action :remove
      ignore_failure true
    end

    %w(/etc/redborder-scanner /usr/share/redborder-scanner /etc/sysconfig/rb-scanner-request).each do |path|
      directory path do
        recursive true
        action :delete
        only_if { ::File.directory?(path) }
      end
      file path do
        action :delete
        only_if { ::File.file?(path) }
      end
    end

    dnf_package 'redborder-scanner' do
      action :upgrade
    end

    # the engine runs with the user of whoever starts it: the webui on the
    # managers, redborder-satellite on the proxies
    engine_group = new_resource.engine_group
    if engine_group
      # Same as the %pre of its package (getent || groupadd -r), which may run later
      group engine_group do
        system true
      end
    else
      # Ask the system: node['etc'] is nil because the ohai Passwd plugin is optional
      engine_group = %w(webui redborder-satellite).find { |g| group_exists?(g) } || 'root'
    end

    %w(/var/lib/rb-scanner /var/lib/rb-scanner/runs /var/log/rb-scanner).each do |dir|
      directory dir do
        owner 'root'
        group engine_group
        mode '0770'
        recursive true
      end
    end

    Chef::Log.info('redborder-scanner (rb-scanner engine) has been configured correctly.')
  rescue => e
    Chef::Log.error("#{e.message} (#{e.backtrace&.first})")
  end
end

action :remove do
  begin
    service 'redborder-scanner' do
      ignore_failure true
      supports status: true, enable: true
      action [:stop, :disable]
      only_if { ::File.exist?('/usr/lib/systemd/system/redborder-scanner.service') }
    end

    %w(rb-scanner-request redborder-scanner).each do |pkg|
      dnf_package pkg do
        action :remove
        ignore_failure true
      end
    end

    Chef::Log.info('redborder-scanner has been removed correctly.')
  rescue => e
    Chef::Log.error("#{e.message} (#{e.backtrace&.first})")
  end
end

# The engine is not a network service anymore: nothing to register. Kept for
# the nodes that registered the old poller in consul.
action :register do
  Chef::Log.info('redborder-scanner is not a consul service anymore')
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
    Chef::Log.error("#{e.message} (#{e.backtrace&.first})")
  end
end
