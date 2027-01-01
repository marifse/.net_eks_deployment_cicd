export ecr_api_repository_url=$1

echo "URL to use is: "+ $ecr_api_repository_url

#git clone https://github.com/marifse/YoutubeVideos.git ./app-stack-frontend
cd './app-stack-api'
#git branch main
cd 'Movies Docker MSSQL'

docker build -t $ecr_api_repository_url:latest -f Movies.Presentation/Dockerfile .

docker login -u AWS -p $(aws ecr get-login-password --region us-east-1) $ecr_api_repository_url
docker push $ecr_api_repository_url:latest