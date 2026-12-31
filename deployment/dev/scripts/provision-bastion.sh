sudo yum update -y
echo 'ssh-rsa abcdefghijklmnopqrstuvwxyz_public_key' >> /home/ec2-user/.ssh/authorized_keys           #replace your public key here
sudo mkdir /Users
useradd -d /Users/DevOps -G root -m -s /bin/bash devops
echo "devops ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/90-cloud-init-users
sudo cp -R /home/ec2-user/.ssh /Users/DevOps
sudo chown -R devops:devops /Users/DevOps/.ssh
#usermod -s /usr/sbin/nologin ec2-user      #uncomment this to disable the default ec2-user