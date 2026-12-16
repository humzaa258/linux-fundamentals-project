# ---------------------------------------------------------------
# Dockerfile - packages the portfolio website into an nginx image
#
# Build : docker build -t mysite:1.0 .
# Run   : docker run -d --name portfolio-web --restart unless-stopped -p 80:80 mysite:1.0
# ---------------------------------------------------------------

# 1. Start from the small official nginx web server image (Alpine Linux, ~20 MB)
FROM nginx:alpine

# 2. Information about the image (shown by: docker inspect mysite:1.0)
LABEL maintainer="Hamza Ghafoor" \
      description="Portfolio website - Linux Fundamentals semester project"

# 3. Copy our website files into the folder that nginx serves by default
COPY site/ /usr/share/nginx/html/

# 4. Document that the container listens on port 80 (HTTP)
EXPOSE 80

# nginx:alpine already starts nginx in the foreground, so no CMD is needed.
