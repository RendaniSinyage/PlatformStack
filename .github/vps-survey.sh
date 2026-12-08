#!/bin/bash
DB=p_platform_usesticks_com_a96ced1e
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select doctype, data::json->>'status', count(*) from \"tabPulsar Document\" where doctype in ('Docker Instance','Company Subscription','Server Agent') group by 1,2"
docker exec platform-app-1 python3 -c '
import urllib.request
for u in ["http://model-gateway:8080/","http://sticks-engine-model-gateway-1:8080/","https://usesticks.com/","https://usesticks.com/funding","https://rokct.ai/","https://cortexagency.co/","https://www.payfast.co.za/","https://api.payfast.co.za/ping","https://platform.usesticks.com/"]:
  try: r=urllib.request.urlopen(u,timeout=4); print(u,r.status)
  except Exception as e: print(u,"ERR",getattr(e,"code",type(e).__name__))'
docker exec platform-app-1 env | grep -oE '^[A-Z_]*(PORTA|VOIP|PAYFAST)[A-Z_]*='
docker inspect sticks-engine-model-gateway-1 --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'; docker inspect platform-app-1 --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'
