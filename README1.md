# Jenkins GitHub SSH Authentication on AWS EC2

A practical DevOps project demonstrating how to configure secure SSH authentication between Jenkins running on an AWS EC2 Ubuntu server and a GitHub repository.

This project solves the common `Permission denied (publickey)` error encountered when Jenkins tries to clone a private GitHub repository.

## 🚀 Project Overview

Jenkins runs under its own Linux user (`jenkins`), not the `root` user. Therefore, SSH keys stored under `/root/.ssh/` are not automatically accessible to Jenkins.

This project demonstrates how to:

- Generate a dedicated SSH key for Jenkins.
- Configure GitHub SSH authentication.
- Add the Jenkins public key to GitHub Deploy Keys.
- Verify SSH connectivity.
- Configure Jenkins credentials.
- Clone a private GitHub repository using a Jenkins Pipeline.

## 🛠️ Technologies Used

| Technology | Purpose |
|---|---|
| AWS EC2 | Cloud server |
| Ubuntu | Operating system |
| Jenkins | CI/CD automation |
| Git | Version control |
| GitHub | Source code repository |
| SSH | Secure authentication |
| Java 21 | Jenkins runtime |

## 🏗️ Architecture

```text
        Developer
            |
            | Push Code
            v
       GitHub Repository
            |
            | SSH Authentication
            |
            v
      AWS EC2 Instance
            |
            v
          Jenkins
            |
            | Runs as jenkins user
            |
            v
      /var/lib/jenkins/.ssh/
            |
            | Private SSH Key
            |
            v
       GitHub Authentication
            |
            v
      Repository Checkout
```

## 📋 Step 1: Generate SSH Key for Jenkins

Generate a dedicated Ed25519 SSH key for the Jenkins user.

```bash
sudo -u jenkins -H ssh-keygen \
-t ed25519 \
-C "jenkins-github" \
-f /var/lib/jenkins/.ssh/id_ed25519 \
-N ""
```

## 📋 Step 2: Configure SSH Permissions

```bash
sudo chown -R jenkins:jenkins /var/lib/jenkins/.ssh

sudo chmod 700 /var/lib/jenkins/.ssh

sudo chmod 600 /var/lib/jenkins/.ssh/id_ed25519

sudo chmod 644 /var/lib/jenkins/.ssh/id_ed25519.pub
```

## 📋 Step 3: Copy the Public Key

```bash
sudo cat /var/lib/jenkins/.ssh/id_ed25519.pub
```

Copy the public key.

**Important:** Never share your private SSH key.

## 📋 Step 4: Configure GitHub Deploy Keys

1. Open your GitHub repository.
2. Navigate to Settings.
3. Select Deploy Keys.
4. Click Add Deploy Key.
5. Enter the title: `Jenkins EC2 SSH`.
6. Paste the generated public key..
7. Keep write access disabled.
8. Click Add Key.

Repository:

https://github.com/ChandraShekharSaini/Java-springboot-project

## 📋 Step 5: Test SSH Authentication

Execute the following command:

```bash
sudo -u jenkins -H ssh \
-i /var/lib/jenkins/.ssh/id_ed25519 \
-o IdentitiesOnly=yes \
-T git@github.com
```

Expected output:

```text
Hi ChandraShekharSaini! You've successfully authenticated,
but GitHub does not provide shell access.
```

## 📋 Step 6: Test GitHub Repository Access

```bash
sudo -u jenkins -H git \
-c core.sshCommand="ssh -i /var/lib/jenkins/.ssh/id_ed25519 -o IdentitiesOnly=yes" \
ls-remote git@github.com:ChandraShekharSaini/Java-springboot-project.git
```

If authentication is successful, Git displays the repository references and branch information.

## 📋 Step 7: Configure Jenkins Credentials

Navigate to:

**Manage Jenkins → Credentials → System → Global Credentials → Add Credentials**

Configure:

| Field | Value |
|---|---|
| Kind | SSH Username with private key |
| Username | git |
| ID | github-ssh-key |
| Private Key | Enter directly |

Paste the private key from:

```bash
sudo cat /var/lib/jenkins/.ssh/id_ed25519
```

Keep the private key secret.

## 📋 Step 8: Configure Jenkins Pipeline

Use the following Jenkinsfile to clone your GitHub repository:

```groovy
pipeline {
    agent any

    stages {

        stage('Checkout Project') {
            steps {
                git branch: 'main',
                    credentialsId: 'github-ssh-key',
                    url: 'git@github.com:ChandraShekharSaini/Java-springboot-project.git'
            }
        }

        stage('Verify Checkout') {
            steps {
                sh 'pwd'
                sh 'ls -la'
            }
        }
    }
}
```

## 🔐 Security Best Practices

- Never commit private SSH keys to GitHub.
- Use separate SSH keys for Jenkins and personal accounts.
- Remove compromised SSH keys from GitHub.
- Use read-only Deploy Keys wherever possible.
- Store private keys in Jenkins Credentials.
- Restrict EC2 security group access.
- Avoid running Jenkins as root.

## 🧠 Key Learnings

1. Understanding Linux users and file permissions.
2. Understanding SSH public-key authentication.
3. Configuring GitHub Deploy Keys.
4. Managing Jenkins credentials.
5. Troubleshooting GitHub `Permission denied (publickey)` errors.
6. Automating repository checkout using Jenkins Pipeline.
7. Understanding CI/CD integration between GitHub and Jenkins.

## 🎯 Project Outcome

Successfully configured SSH-based authentication between Jenkins hosted on AWS EC2 and a private GitHub repository, enabling Jenkins to securely access source code for automated CI/CD pipelines.

---

**Author:** Chandra Shekhar Saini

**Project:** Jenkins GitHub SSH Integration

**Repository:** Java-springboot-project


git status
git log -1 --oneline
git ls-remote origin refs/heads/main