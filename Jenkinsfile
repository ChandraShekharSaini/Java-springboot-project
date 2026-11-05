pipeline {
    agent any

    environment {
        // ============================================================
        // AWS Settings
        // ============================================================
        AWS_REGION = 'us-east-1'

        // ============================================================
        // Repository Identity
        // ============================================================
        PROJECT_REPO = 'git@github.com:ChandraShekharSaini/Java-springboot-project.git'

        // ============================================================
        // Runtime Execution Paths
        // ============================================================
        TERRAFORM_DIR       = 'terraform'
        IMAGE_NAME          = 'springboot-app'
        FRONTEND_IMAGE_NAME = 'streamlit-app'
        IMAGE_TAG           = "${BUILD_NUMBER}"
    }

    stages {
        // ============================================================
        // 1. Ingest Infrastructure Target Repositories
        // ============================================================
        stage('Checkout Project') {
            steps {
            git branch: 'main',
            credentialsId: 'github-ssh',
            url: "${PROJECT_REPO}"

            }
     }


        // ============================================================
        // 2. Provision Infrastructure Lifecycle
        // ============================================================
        stage('Terraform Init') {
            steps {
                dir("${TERRAFORM_DIR}") {
                    sh 'terraform init'
                }
            }
        }

        stage('Terraform Plan') {
            steps {
                dir("${TERRAFORM_DIR}") {
                    sh 'terraform plan -out=tfplan'
                }
            }
        }

        stage('Terraform Apply') {
            steps {
                dir("${TERRAFORM_DIR}") {
                    sh 'terraform apply -auto-approve tfplan'
                }
            }
        }

        // ============================================================
        // 3. Collect Runtime Architecture Targets
        // ============================================================
        stage('Get AWS Resource IDs') {
            steps {
                dir("${TERRAFORM_DIR}") {
                    script {
                        env.BACKEND_EC2_ID     = sh(script: 'terraform output -raw private_backend_instance_id', returnStdout: true).trim()
                        env.FRONTEND_EC2_ID    = sh(script: 'terraform output -raw private_frontend_instance_id', returnStdout: true).trim()
                        env.BACKEND_PRIVATE_IP  = sh(script: 'terraform output -raw private_backend_instance_ip', returnStdout: true).trim()
                        env.FRONTEND_PRIVATE_IP = sh(script: 'terraform output -raw private_frontend_instance_ip', returnStdout: true).trim()
                        env.ECR_REPOSITORY      = sh(script: 'terraform output -raw ecr_repository_url', returnStdout: true).trim()

                        echo "=========================================="
                        echo "EXTRACTED METRICS"
                        echo "=========================================="
                        echo "Backend Target Node  : ${env.BACKEND_EC2_ID}"
                        echo "Backend Private IP   : ${env.BACKEND_PRIVATE_IP}"
                        echo "Frontend Target Node : ${env.FRONTEND_EC2_ID}"
                        echo "Frontend Private IP  : ${env.FRONTEND_PRIVATE_IP}"
                        echo "Remote ECR Endpoint  : ${env.ECR_REPOSITORY}"
                        echo "=========================================="
                    }
                }
            }
        }

        // ============================================================
        // 4. Artifact Creation and Packaging
        // ============================================================
        stage('Maven Build') {
            steps {
                dir('backend') {
                    sh 'mvn clean package -DskipTests'
                }
            }
        }

        stage('Backend Docker Build') {
            steps {
                dir('backend') {
                    sh """
                        docker build \
                            -t ${IMAGE_NAME}:${IMAGE_TAG} \
                            -t ${IMAGE_NAME}:latest .
                    """
                }
            }
        }

        stage('Frontend Docker Build') {
            steps {
                dir('frontend') {
                    sh """
                        docker build \
                            -t ${FRONTEND_IMAGE_NAME}:${IMAGE_TAG} \
                            -t ${FRONTEND_IMAGE_NAME}:latest .
                    """
                }
            }
        }

        // ============================================================
        // 5. Container Registry Push Processes
        // ============================================================
        stage('Login to ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} | \
                    docker login --username AWS --password-stdin ${ECR_REPOSITORY}
                """
            }
        }

        stage('Push Application Docker Images') {
            steps {
                sh """
                    echo "=========================================="
                    echo "REGISTRATION TIMELINE STARTED"
                    echo "=========================================="
                    
                    docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${ECR_REPOSITORY}:${IMAGE_NAME}-${IMAGE_TAG}
                    docker tag ${IMAGE_NAME}:latest ${ECR_REPOSITORY}:${IMAGE_NAME}-latest
                    
                    docker tag ${FRONTEND_IMAGE_NAME}:${IMAGE_TAG} ${ECR_REPOSITORY}:${FRONTEND_IMAGE_NAME}-${IMAGE_TAG}
                    docker tag ${FRONTEND_IMAGE_NAME}:latest ${ECR_REPOSITORY}:${FRONTEND_IMAGE_NAME}-latest

                    docker push ${ECR_REPOSITORY}:${IMAGE_NAME}-${IMAGE_TAG}
                    docker push ${ECR_REPOSITORY}:${IMAGE_NAME}-latest

                    docker push ${ECR_REPOSITORY}:${FRONTEND_IMAGE_NAME}-${IMAGE_TAG}
                    docker push ${ECR_REPOSITORY}:${FRONTEND_IMAGE_NAME}-latest
                """
            }
        }

        // ============================================================
        // 6. Deploy Backend Layer via Systems Manager
        // ============================================================
        
        
stage('Deploy Backend to Private EC2') {
    steps {
        script {
            echo "Deploying Backend to: ${BACKEND_EC2_ID}"

            def registry = ECR_REPOSITORY.split('/')[0]
            def image = "${ECR_REPOSITORY}:${IMAGE_NAME}-${IMAGE_TAG}"

            def commands = [
                "set -e",
                "echo ===== BACKEND DEPLOYMENT STARTED =====",
                "aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${registry}",
                "docker pull ${image}",
                "docker stop ${IMAGE_NAME} || true",
                "docker rm ${IMAGE_NAME} || true",
                "docker run -d --restart unless-stopped --name ${IMAGE_NAME} -p 8084:8084 ${image}",
                "sleep 10",
                "docker ps -a",
                "docker logs --tail 50 ${IMAGE_NAME}",
                "echo ===== BACKEND DEPLOYMENT COMPLETED ====="
            ]

            def parameters = groovy.json.JsonOutput.toJson([
                commands: commands
            ])

            writeFile(
                file: 'ssm-backend-parameters.json',
                text: parameters
            )

            // Send SSM command
            def backendCommandId = sh(
                script: """
                    aws ssm send-command \
                        --region "${AWS_REGION}" \
                        --instance-ids "${BACKEND_EC2_ID}" \
                        --document-name "AWS-RunShellScript" \
                        --parameters file://ssm-backend-parameters.json \
                        --query 'Command.CommandId' \
                        --output text
                """,
                returnStdout: true
            ).trim()

            echo "SSM Command ID: ${backendCommandId}"

            // Wait for execution
            sh(
                returnStatus: true,
                script: """
                    aws ssm wait command-executed \
                        --region "${AWS_REGION}" \
                        --command-id "${backendCommandId}" \
                        --instance-id "${BACKEND_EC2_ID}"
                """
            )

            // Retrieve deployment status
            def backendStatus = sh(
                script: """
                    aws ssm get-command-invocation \
                        --region "${AWS_REGION}" \
                        --command-id "${backendCommandId}" \
                        --instance-id "${BACKEND_EC2_ID}" \
                        --query 'Status' \
                        --output text
                """,
                returnStdout: true
            ).trim()

            // Retrieve standard output
            def backendOutput = sh(
                script: """
                    aws ssm get-command-invocation \
                        --region "${AWS_REGION}" \
                        --command-id "${backendCommandId}" \
                        --instance-id "${BACKEND_EC2_ID}" \
                        --query 'StandardOutputContent' \
                        --output text
                """,
                returnStdout: true
            ).trim()

            // Retrieve standard error
            def backendError = sh(
                script: """
                    aws ssm get-command-invocation \
                        --region "${AWS_REGION}" \
                        --command-id "${backendCommandId}" \
                        --instance-id "${BACKEND_EC2_ID}" \
                        --query 'StandardErrorContent' \
                        --output text
                """,
                returnStdout: true
            ).trim()

            echo "======================================"
            echo "BACKEND DEPLOYMENT STATUS: ${backendStatus}"
            echo "======================================"

            echo "BACKEND OUTPUT:"
            echo backendOutput

            echo "BACKEND ERRORS:"
            echo backendError

            if (backendStatus != 'Success') {
                error("Backend deployment failed: ${backendStatus}")
            }

            echo "Backend deployment completed successfully!"
        }
    }
}




        // ============================================================
        // 7. Deploy Frontend Layer via Systems Manager
        // ============================================================
        stage('Deploy Frontend to Private EC2') {
            steps {
                script {
                    echo "Initializing Deployment Stream -> Frontend ID: ${FRONTEND_EC2_ID}"

                    def frontendCommandId = sh(
                        script: """
                            aws ssm send-command \
                                --region "${AWS_REGION}" \
                                --instance-ids "${FRONTEND_EC2_ID}" \
                                --document-name "AWS-RunShellScript" \
                                --parameters '{"commands": ["set -e", "echo ===== SERVICE DEPLOYMENT: FRONTEND =====", "aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REPOSITORY}", "docker pull ${ECR_REPOSITORY}:${FRONTEND_IMAGE_NAME}-${IMAGE_TAG}", "docker stop ${FRONTEND_IMAGE_NAME} || true", "docker rm ${FRONTEND_IMAGE_NAME} || true", "docker run -d --restart unless-stopped --name ${FRONTEND_IMAGE_NAME} -e BACKEND_API_URL=http://${BACKEND_PRIVATE_IP}:8084 -p 8501:8501 ${ECR_REPOSITORY}:${FRONTEND_IMAGE_NAME}-${IMAGE_TAG}", "sleep 5", "docker ps -a", "echo ===== END EXECUTION BRANCH ====="]}' \
                                --query 'Command.CommandId' \
                                --output text
                        """,
                        returnStdout: true
                    ).trim()

                    echo "SSM Reference Tracking ID: ${frontendCommandId}"

                    sh """
                        aws ssm wait command-executed \
                            --region "${AWS_REGION}" \
                            --command-id "${frontendCommandId}" \
                            --instance-id "${FRONTEND_EC2_ID}"
                    """

                    def frontendStatus = sh(
                        script: """
                            aws ssm get-command-invocation \
                                --region "${AWS_REGION}" \
                                --command-id "${frontendCommandId}" \
                                --instance-id "${FRONTEND_EC2_ID}" \
                                --query 'Status' \
                                --output text
                        """,
                        returnStdout: true
                    ).trim()

                    if (frontendStatus != 'Success') {
                        error("Frontend engine deployment halted with errors. Remote status: ${frontendStatus}")
                    }
                    echo "Frontend cluster operations marked SUCCESSFUL."
                }
            }
        }
    }
}