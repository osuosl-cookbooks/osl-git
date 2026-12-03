resource_name :osl_git_daemon
provides :osl_git_daemon
unified_mode true

default_action :create

property :root, String, default: '/var/lib/git'
property :base_path_relaxed, [true, false], default: true
property :user_path, [true, false, String], default: true
property :export_all, [true, false], default: false
property :syslog, [true, false], default: true
property :verbose, [true, false], default: true
property :timeout, Integer, default: 3600
property :init_timeout, Integer, default: 10
property :max_connections_per_source, Integer, default: 3
property :max_connections, Integer, default: 50

action :create do
  osl_git_require_el!('osl_git_daemon', 'osl-firewall')

  run_context.include_recipe 'osl-selinux'

  package 'git-daemon'

  osl_systemd_unit_drop_in 'osl-git-daemon-service' do
    unit_name 'git@.service'
    content(
      'Service' => {
        # The empty ExecStart= clears the shipped command, which has --export-all.
        'ExecStart' => ['', "-/usr/libexec/git-core/git-daemon #{daemon_flags}"],
        # Repos are owned by committers, not the daemon's user, so git would refuse them.
        'Environment' => %w(GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0=*),
      }
    )
  end

  osl_systemd_unit_drop_in 'osl-git-daemon-socket' do
    unit_name 'git.socket'
    content(
      'Socket' => {
        'MaxConnections' => new_resource.max_connections,
        'MaxConnectionsPerSource' => new_resource.max_connections_per_source,
      }
    )
  end

  service 'git.socket' do
    action [:enable, :start]
    subscribes :restart, 'osl_systemd_unit_drop_in[osl-git-daemon-socket]', :delayed
  end

  osl_firewall_port 'git'

  if new_resource.user_path
    selinux_boolean 'git_system_enable_homedirs' do
      value true
      persistent true
    end

    selinux_fcontext '/home/[^/]+/git(/.*)?' do
      secontext 'git_sys_content_t'
    end
  end
end

action_class do
  def daemon_flags
    flags = ["--base-path=#{new_resource.root}"]
    flags << '--base-path-relaxed' if new_resource.base_path_relaxed
    flags << (new_resource.user_path.is_a?(String) ? "--user-path=#{new_resource.user_path}" : '--user-path') if new_resource.user_path
    flags << '--export-all' if new_resource.export_all
    flags << '--syslog' if new_resource.syslog
    flags << '--inetd'
    flags << '--verbose' if new_resource.verbose
    flags << "--timeout=#{new_resource.timeout}"
    flags << "--init-timeout=#{new_resource.init_timeout}"
    flags.join(' ')
  end
end
