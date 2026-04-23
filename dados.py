import time
import random
import os

def gerar_carga():
    print("🚀🚀🚀 Iniciando loop de ingestão de dados no bucket 'stage-raw'🚀🚀🚀")
    
    for i in range(1, 11):  # Vamos gerar 10 arquivos
        if random.random() > 0.2:
            particulas = random.randint(30, 100)
            status_particulas = "CONFORME"
        else:
            particulas = 999999  # Valor impossível (ataque/falha)
            status_particulas = "ATTACK_INJECTION_TEST"
        
        # Temperatura (ideal: 20°C a 24°C)
        if random.random() > 0.15:
            temperatura = round(random.uniform(20.0, 24.0), 2)
            status_temp = "CONFORME"
        else:
            temperatura = -999.99  # Valor impossível (ataque/falha)
            status_temp = "ATTACK_INJECTION_TEST"
        
        # Umidade (ideal: 40% a 60%)
        if random.random() > 0.15:
            umidade = round(random.uniform(40.0, 60.0), 2)
            status_umidade = "CONFORME"
        else:
            umidade = 999.99  # Valor impossível (ataque/falha)
            status_umidade = "ATTACK_INJECTION_TEST"

        filename = f"sensor_{i}.json"
        payload = f'{{"sensor": "cleanroom-wafer-01", "particulas": {particulas}, "particulas_status": "{status_particulas}", "temperatura": {temperatura}, "temperatura_status": "{status_temp}", "umidade": {umidade}, "umidade_status": "{status_umidade}"}}'

        comando = f"curl -s -X PUT 'http://localstack-lab:4566/stage-raw/{filename}' -H 'Host: s3.localhost.localstack.cloud' -d '{payload}'"
        os.system(comando)
        
        print(f"[{i}] Partículas: {particulas} ({status_particulas}) | Temp: {temperatura}°C ({status_temp}) | Umidade: {umidade}% ({status_umidade})")
        time.sleep(0.5)

    print("\n✅✅✅Carga de dados finalizada.")

gerar_carga()