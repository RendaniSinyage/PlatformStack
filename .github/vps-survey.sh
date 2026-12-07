for id in 1xXwr6-0000000BqpZ-2bJQ 1xXxll-0000000C01Z-1rGV 1xXxln-0000000C01x-3u6s; do echo "### $id"; sudo -n zgrep -h "$id" /var/log/exim4/mainlog* | cut -c1-300; done
echo "### GMAIL REJECTS 10d"; sudo -n zgrep -h "gmail-smtp-in.*\(550\|421\|5\.7\)" /var/log/exim4/mainlog* | wc -l; sudo -n zgrep -h "gmail-smtp-in.*\(550\|421\|5\.7\)" /var/log/exim4/mainlog* | grep -oE "(550|421)[- ][0-9.]+ [^.]{0,90}" | sort | uniq -c | sort -rn | head
echo "### DELIVERED to gmail 10d"; sudo -n zgrep -h "=> sinyage@gmail.com" /var/log/exim4/mainlog* | wc -l
