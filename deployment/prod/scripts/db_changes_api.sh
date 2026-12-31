
RDSHOST=${rds_address}
RDSPASS=${rds_pass}
RDSUSERNAME=${rds_username}
RDSDBNAME=${rds_db_name}
FEURL=${fe_url}

git clone https://github.com/RemigiuszZalewski/YoutubeVideos.git ./app-stack-api

cd './app-stack-api'
#git branch main
cd 'Movies Docker MSSQL'

sudo gsed -i "s/database.server/$RDSHOST/g" './Movies.Presentation/appsettings.json'
sudo gsed -i "s/SuperPassword123/$RDSPASS/g" './Movies.Presentation/appsettings.json'
sudo gsed -i "s/SA/$RDSUSERNAME/g" './Movies.Presentation/appsettings.json'
sudo gsed -i "s/MoviesDb/$RDSDBNAME/g" './Movies.Presentation/appsettings.json'
sudo gsed -i "s@http://localhost:5000@$FEURL@g" './Movies.Presentation/Program.cs'

