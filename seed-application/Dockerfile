FROM bash:5.2

WORKDIR /app

# Install curl for API requests
RUN apk add --no-cache curl

# Copy only the files this container needs
COPY add_data.sh .
COPY goals.mmd .
COPY goals.mmv .

# Make the script executable
RUN chmod +x add_data.sh

# Run the seed script on container start
CMD ["./add_data.sh"]