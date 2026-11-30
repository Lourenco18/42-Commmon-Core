# ============================================================================
#  Inception - Makefile
# ============================================================================
LOGIN          := dasantos

DATA_DIR       := /home/$(LOGIN)/data
COMPOSE_FILE   := srcs/docker-compose.yml
ENV_FILE       := srcs/.env
COMPOSE        := docker compose -f $(COMPOSE_FILE) --env-file $(ENV_FILE)

.PHONY: all up build down stop start restart logs ps clean fclean prepare secrets re

all: up

# Host directories backing the two named volumes
prepare:
	@mkdir -p $(DATA_DIR)/db
	@mkdir -p $(DATA_DIR)/wordpress
	@echo "Data directories ready in $(DATA_DIR)"

# Generate any missing secret file with a random password, so a fresh
# `git clone` works immediately (secrets are never stored in git).
secrets:
	@mkdir -p secrets
	@for f in db_password db_root_password credentials wp_user_password; do \
		[ -f secrets/$$f.txt ] || openssl rand -base64 18 > secrets/$$f.txt; \
	done
	@echo "Secrets ready in ./secrets"

up: prepare secrets
	$(COMPOSE) up -d --build

build: prepare secrets
	$(COMPOSE) build

down:
	$(COMPOSE) down

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

restart: down up

logs:
	$(COMPOSE) logs -f

ps:
	$(COMPOSE) ps

clean: down
	docker system prune -f

fclean: clean
	docker volume prune -f
	sudo rm -rf $(DATA_DIR)/db $(DATA_DIR)/wordpress

re: fclean all
