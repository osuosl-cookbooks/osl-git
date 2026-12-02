resource_name :osl_git_http_backend
provides :osl_git_http_backend
unified_mode true

default_action :create

property :root, String, default: '/var/lib/git'
property :user_repos, [true, false], default: false
# EL's apache_dir; the apache2 cookbook's helper isn't loaded unless the caller depends on it.
property :path, String, default: lazy { "/etc/httpd/sites-available/#{name}_git_http_backend.conf" }

action :create do
  osl_git_require_el!('osl_git_http_backend', 'osl-apache')

  run_context.include_recipe 'osl-selinux'

  apache2_module 'cgid' do
    notifies :reload, 'apache2_service[osuosl]'
  end

  selinux_fcontext "#{new_resource.root}(/.*)?" do
    secontext 'git_sys_content_t'
  end

  if new_resource.user_repos
    %w(httpd_enable_homedirs httpd_read_user_content).each do |b|
      selinux_boolean b do
        value true
        persistent true
      end
    end

    selinux_fcontext '/home/[^/]+/git(/.*)?' do
      secontext 'git_sys_content_t'
    end
  end

  template new_resource.path do
    cookbook 'osl-git'
    source 'git_http_backend.conf.erb'
    variables(
      root: new_resource.root,
      user_repos: new_resource.user_repos
    )
    notifies :reload, 'apache2_service[osuosl]'
  end
end
