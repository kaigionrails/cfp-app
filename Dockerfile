FROM mirror.gcr.io/library/ruby:4.0.10-bookworm as builder
WORKDIR /app

# Install the exact Node version pinned in .node-version (package.json engines requires it)
COPY .node-version /app/
RUN NODE_VERSION=$(cat .node-version) \
    && apt-get update \
    && apt-get install -y curl git libpq-dev build-essential imagemagick libyaml-dev \
    && curl -sL "https://deb.nodesource.com/setup_${NODE_VERSION%%.*}.x" | bash - \
    && apt-get install -y "nodejs=${NODE_VERSION}-1nodesource1" \
    && rm -rf /var/lib/apt/lists/*

# The Gemfile reads config/website_flag.rb, and Bundler needs the website engine's gemspec
# to resolve its path source even when the engine is not installed
COPY Gemfile Gemfile.lock .ruby-version /app/
COPY config/website_flag.rb /app/config/
COPY engines/cfp_website/cfp_website.gemspec /app/engines/cfp_website/
RUN bundle config set deployment true \
	&& bundle config set without test \
	&& bundle config set path vendor/bundle
RUN bundle install
COPY package.json yarn.lock /app/
RUN npm install -g yarn@$(node -p "require('./package.json').engines.yarn") \
    && yarn install --frozen-lockfile
COPY . /app/
RUN RAILS_ENV=production SECRET_KEY_BASE=sample APP_HOST=localhost bin/rails assets:precompile

LABEL service="cfp-app"

ENV PORT 3000
ENTRYPOINT ["bin/docker-entrypoint"]
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
