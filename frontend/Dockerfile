# References:
  # https://dev.to/this-is-angular/multi-stage-docker-builds-with-angular-and-nginx-4j9d
  # https://docs.docker.com/guides/angular/containerize/
  # https://malcoded.com/posts/angular-docker/

# Build Angular app
FROM node:20 AS builder

# Set working directory
WORKDIR /app

# Copy package.json and package-lock.json (cache dependencies)
COPY package*.json ./

# Install dependencies
RUN npm install

# Copy everything in /frontend into the container map /app
COPY . .


# --configuration=production (Build the Angular app in production mode)
# --output-path=dist ( build maps goes to dist folder)
RUN npm run build -- --output-path=dist --configuration=production

#  Serve with Nginx
FROM nginx:alpine

#  Remove nginx welcome page
RUN rm -rf /usr/share/nginx/html/*

# Copy the builder angular to the nginx
COPY --from=builder /app/dist/browser /usr/share/nginx/html

# Expose port 80 ( container uses port 80)
EXPOSE 80

# Start Nginx server in the container and keeps it running in the foreground (deamon off)
CMD ["nginx", "-g", "daemon off;"]
