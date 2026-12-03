host = 'git.example.org'

# A lambda, not a def: methods at the top of a profile aren't visible inside controls.
# sh -c because train runs `sudo <command>`, which would apply only to the first statement.
git_cmd = lambda do |body|
  "sh -c 'export GIT_SSL_NO_VERIFY=1; d=$(mktemp -d); { #{body}; } 2>&1; rc=$?; rm -rf $d; exit $rc'"
end

control 'git-server-daemon' do
  title 'git:// serves exported repos only, with relaxed paths'

  describe port(9418) do
    it { should be_listening }
  end

  describe command(git_cmd.call("git clone -q git://#{host}/exported $d/c")) do
    its('exit_status') { should eq 0 }
  end

  describe command(git_cmd.call("git clone -q git://#{host}/exported.git $d/c")) do
    its('exit_status') { should eq 0 }
  end

  describe command(git_cmd.call("git clone -q git://#{host}/~gituser/git/mine.git $d/c")) do
    its('exit_status') { should eq 0 }
  end

  describe command(git_cmd.call("git clone -q git://#{host}/hidden $d/c")) do
    its('exit_status') { should_not eq 0 }
    its('stdout') { should match(/not exported|access denied/i) }
  end

  describe command('sudo iptables -S; sudo nft list ruleset') do
    its('stdout') { should match(/9418/) }
  end

  describe file('/etc/systemd/system/git.socket.d/osl-git-daemon-socket.conf') do
    its('content') { should match(/^MaxConnectionsPerSource = 3$/) }
    its('content') { should match(/^MaxConnections = 50$/) }
  end

  describe command('systemctl show git.socket -p MaxConnectionsPerSource -p MaxConnections') do
    its('stdout') { should match(/^MaxConnectionsPerSource=3$/) }
    its('stdout') { should match(/^MaxConnections=50$/) }
  end

  describe command('systemctl show git@test.service -p ExecStart -p Environment') do
    its('stdout') { should match(%r{--base-path=/var/lib/git --base-path-relaxed --user-path}) }
    its('stdout') { should_not match(/--export-all/) }
    its('stdout') { should match(/GIT_CONFIG_COUNT=1/) }
  end
end

control 'git-server-http' do
  title 'Read-only smart HTTP through git-http-backend'

  %w(exported exported.git git/exported.git).each do |repo|
    describe command(git_cmd.call("git clone -q https://#{host}/#{repo} $d/c")) do
      its('exit_status') { should eq 0 }
    end
  end

  describe command(git_cmd.call("git clone -q https://#{host}/~gituser/git/mine.git $d/c")) do
    its('exit_status') { should eq 0 }
  end

  describe command(git_cmd.call("git clone -q https://#{host}/hidden.git $d/c")) do
    its('exit_status') { should_not eq 0 }
    its('stdout') { should match(/403|404|not found/i) }
    its('stdout') { should_not match(/SSL/) }
  end

  describe command(git_cmd.call("git clone -q http://#{host}/exported.git $d/c")) do
    its('exit_status') { should eq 0 }
  end

  describe command(git_cmd.call("git clone -q https://#{host}/exported.git $d/c && cd $d/c && " \
                   'git -c user.name=t -c user.email=t@example.org commit -q --allow-empty -m x && git push origin HEAD')) do
    its('exit_status') { should_not eq 0 }
    its('stdout') { should match(/403/) }
  end

  describe command("curl -sk -o /dev/null -w '%{http_code}' 'https://#{host}/exported.git/info/refs?service=git-receive-pack'") do
    its('stdout') { should eq '403' }
  end

  describe command("curl -sk -X POST -o /dev/null -w '%{http_code}' https://#{host}/exported.git/git-receive-pack") do
    its('stdout') { should eq '403' }
  end

  %w(http https).each do |scheme|
    describe command("curl -sk -w '%{http_code}' #{scheme}://#{host}/.well-known/acme-challenge/test") do
      its('stdout') { should match(/ok\n200$/) }
    end
  end

  describe command("curl -s -o /dev/null -w '%{http_code}' http://plain.example.org/x/HEAD") do
    its('stdout') { should eq '404' }
  end

  describe file('/var/log/audit/audit.log') do
    its('content') { should_not match(/^type=AVC/) }
  end
end
