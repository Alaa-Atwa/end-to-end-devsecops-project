FROM node:20-alpine as build 

WORKDIR /app 

COPY package.json /app 

RUN npm ci && npm cache clean --force  

COPY . . 

RUN npm run build 

FROM nginx:1.27-alpine as production 

# clean any old nginx configurations
RUN rm -rf /etc/nginx/conf.d/default.conf /usr/share/nginx/html/*

COPY nginx.conf /etc/nginx/conf.d/default.conf 

COPY --from=build /app/dist /usr/share/nginx/html 
# dist is created from > npm run build

# run nginx as non-root
RUN chown -R nginx:nginx /usr/share/nginx/html && \
    chown -R nginx:nginx /var/cache/nginx && \
    chown -R nginx:nginx /var/log/nginx && \
    touch /var/run/nginx.pid && \
    chown -R nginx:nginx /var/run/nginx.pid

USER nginx 

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]