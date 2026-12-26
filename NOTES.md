docker compose ps         # status
docker compose stop       # stop, keeps data
docker compose start      # start again
docker compose down       # remove the container, keeps data
docker compose down -v    # removes the data volume too, so use with care
docker compose logs --tail 20



docker exec -it bookshop-mysql mysql -uroot -p bookshop