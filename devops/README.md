Steps to Build and run docker container:

docker build -t devops-service:v1 ./service

docker run -d \
  -p 8080:8080 \
  -e APP_NAME=devops-service \
  -e VERSION=1.0.0 \
  --name devops-test \
  devops-service:v1

  docker ps -a

  curl -I http://localhost:8080
  
  curl -I http://localhost:8080/healthz

  chmod +x ./script.sh
  ./script.sh
  
