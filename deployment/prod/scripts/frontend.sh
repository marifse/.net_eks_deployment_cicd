
export api_url=$1
echo "API URL to use is: "+ $api_url
git clone https://github.com/RemigiuszZalewski/YoutubeVideos.git ./app-stack-frontend
cd ./app-stack-frontend
#git branch main
cd 'Movies Docker MSSQL'

gsed -i "s@https://localhost:3001@$api_url@g" './Movies.Presentation/Client/Movies/config.ts'

cd 'Movies.Presentation/Client/Movies'
npm install
npm run build
cd dist
aws s3 sync . s3://rbs-frontend-prod