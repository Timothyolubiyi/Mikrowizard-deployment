# Mikrowizard-deployment
Mikrotik Monitoring tools








# Jenkins Credentials Setup (Important)

In Jenkins:

Go to Manage Jenkins → Credentials
Add:
SSH Username with Private Key
ID: ec2-ssh-key

Used in pipeline:
sshagent(['ec2-ssh-key'])