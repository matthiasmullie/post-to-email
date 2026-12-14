publish:
	docker buildx build --push --platform linux/arm/v7,linux/arm64/v8,linux/amd64 --tag matthiasmullie/post-to-email .

test:
	docker build -t post-to-email .
	docker run --rm -d \
		--name=post-to-email-1 \
		-p 8881:80 \
		-e ALLOW_ORIGIN="*" \
		-e DSN="smtp://user:pass@smtp.example.com:587" \
		-e RECIPIENT="Matthias Mullie <post-to-email@mullie.eu>" \
		post-to-email
	docker run --rm -d \
		--name=post-to-email-2 \
		-p 8882:80 \
		-e DSN="smtp://user:pass@smtp.example.com:587" \
		-e RECIPIENT="Matthias Mullie <post-to-email@mullie.eu>" \
		post-to-email
	docker run --rm -d \
		--name=post-to-email-3 \
		-p 8883:80 \
		-e ALLOW_ORIGIN="*" \
		-e RECIPIENT="Matthias Mullie <post-to-email@mullie.eu>" \
		post-to-email
	docker run --rm -d \
		--name=post-to-email-4 \
		-p 8884:80 \
		-e ALLOW_ORIGIN="*" \
		-e DSN="smtp://user:pass@smtp.example.com:587" \
		-e RECIPIENT="Matthias Mullie <post-to-email@mullie.eu>" \
		-e HONEYPOT="honeypot" \
		post-to-email
	sleep 3
	RESPONSE_1="$$(curl -s http://localhost:8881/?SENDER=test@example.com)";\
	RESPONSE_2="$$(curl -s http://localhost:8882/?SENDER=test@example.com)";\
	RESPONSE_3="$$(curl -s http://localhost:8883/?SENDER=test@example.com)";\
	RESPONSE_4A="$$(curl -s http://localhost:8884/?SENDER=test@example.com)";\
	RESPONSE_4B="$$(curl -s -d honeypot=value http://localhost:8884/?SENDER=test@example.com)";\
	docker stop post-to-email-1;\
	docker stop post-to-email-2;\
	docker stop post-to-email-3;\
	docker stop post-to-email-4;\
	docker rmi post-to-email;\
	test "$$RESPONSE_1" = "OK" &&\
	test "$$RESPONSE_2" = "Missing config for 'ALLOW_ORIGIN'" &&\
	test "$$RESPONSE_3" = "Missing config for 'DSN'" &&\
	test "$$RESPONSE_4A" = "OK" &&\
	test "$$RESPONSE_4B" = "Spam detected"

composer_update:
	docker image rm -f matthiasmullie/post-to-email;\
	echo '{}' > composer.lock;\
	docker build -t matthiasmullie/post-to-email .;\
	docker run -v $$(pwd):/var/www/html matthiasmullie/post-to-email composer update

serve:
	docker build -t matthiasmullie/post-to-email .
	docker run --rm -v $$(pwd):/var/www/html -p 80:80 -e DEBUG=1 -e ALLOW_ORIGIN="*" matthiasmullie/post-to-email

mail:
	curl -s \
		-d DSN=smtp%3A%2F%2Fuser%3Apass%40smtp.example.com%3Aport \
		-d SENDER=test%40example.com \
		-d RECIPIENT=post-to-email%40mullie.eu \
		-d SUBJECT=Test \
		-d content=Test \
		http://localhost:80
