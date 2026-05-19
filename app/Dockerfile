FROM wordpress:php8.5

RUN apt-get update && apt-get install -y --no-install-recommends \
  less \
  default-mysql-client \
  netcat-openbsd \
  && rm -rf /var/lib/apt/lists/*

RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
  && chmod +x wp-cli.phar \
  && mv wp-cli.phar /usr/local/bin/wp \
  && wp --info --allow-root

COPY docker/entrypoint.sh /usr/local/bin/custom-entrypoint.sh
RUN chmod +x /usr/local/bin/custom-entrypoint.sh
COPY wp-content/ /var/www/html/wp-content/
COPY wp-config/wp-config.php /usr/src/wordpress/wp-config-custom.php
RUN chown -R www-data:www-data /var/www/html/wp-content

EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/custom-entrypoint.sh"]
CMD ["apache2-foreground"]
