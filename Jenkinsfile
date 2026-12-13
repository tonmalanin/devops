pipeline {
    agent any
    options { disableConcurrentBuilds() }
    environment {
        NEXUS_URL = 'http://nexus:8081/repository/lab-app'
    }
    stages {
        stage('Build') {
            steps {
                sh 'mkdir -p out && CGO_ENABLED=0 go build -trimpath -o out/lab-app .'
            }
        }
        stage('Static analysis') {
            steps { sh 'go vet ./...' }
        }
        stage('Unit tests') {
            steps {
                sh '''
                    rm -rf allure-results
                    status=0
                    go test -json -count=1 ./... > test-results.json || status=$?
                    cat test-results.json
                    python3 ci/allure.py
                    exit "$status"
                '''
            }
            post {
                always {
                    allure results: [[path: 'allure-results']]
                }
            }
        }
        stage('Upload to Nexus') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'nexus_cred', usernameVariable: 'NEXUS_USER', passwordVariable: 'NEXUS_PASSWORD')]) {
                    sh '''
                        set +x
                        curl --fail --silent --show-error -u "$NEXUS_USER:$NEXUS_PASSWORD" --upload-file out/lab-app "$NEXUS_URL/$BUILD_NUMBER/lab-app"
                    '''
                }
            }
        }
        stage('Run deploy job') {
            steps {
                build job: 'lab-deploy', parameters: [string(name: 'ARTIFACT_VERSION', value: env.BUILD_NUMBER)], wait: false
            }
        }
    }
}
