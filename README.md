# DeepLearningLifeSciences
Example code from the book "Deep Learning for the Life Sciences"

---

## Docker 실행 환경

이 저장소는 `deepchemio/deepchem:2.4.0` 이미지를 베이스로 한 Docker 환경에서 실행한다.

```bash
docker compose up -d              # Jupyter Lab 실행 → http://localhost:8888
docker compose exec deepchem bash # 실행 중인 컨테이너에 셸로 붙기
docker compose run --rm deepchem python Chapter04/foo.py   # 스크립트 일회성 실행
```

### 구성 파일

| 파일 | 역할 |
|---|---|
| `Dockerfile` | 베이스 이미지 위에 conda 환경 PATH/로케일을 굽고 추가 패키지를 설치 |
| `requirements.txt` | 베이스 이미지에 **없는** 패키지만 (4개) |
| `docker-compose.yml` | 빌드 설정, 볼륨 마운트, 포트, 기본 명령 |

### 설치된 버전

Python 3.6.12 / deepchem 2.4.0 / rdkit 2020.09.3 / tensorflow 2.3.2 /
numpy 1.19.5 / pandas 1.1.5 / scikit-learn 0.24.0 / matplotlib 3.3.3

추가 설치: seaborn 0.11.2 / opencv-python-headless 4.5.5 / nglview 3.0.8 / jupyterlab 3.2.9

---

## 주의 사항

### 1. conda 환경이 자동으로 활성화되지 않는다

베이스 이미지는 deepchem을 base가 아니라 별도 conda 환경(`/miniconda/envs/deepchem`)에
설치해 두고, 그 환경을 자동으로 활성화하지 않는다. 그냥 `python`을 부르면
**아무것도 깔려 있지 않은 base 환경(Python 3.8)** 이 잡혀서 `import deepchem`부터 실패한다.

`Dockerfile`의 `ENV PATH`가 이걸 처리하므로 compose로 실행하면 신경 쓸 필요가 없다.
다만 `docker run`으로 베이스 이미지를 직접 띄울 때는 아래가 필요하다.

```bash
source /miniconda/etc/profile.d/conda.sh && conda activate deepchem
```

`LANG`/`LC_ALL`도 함께 지정해야 한다. 없으면 python이 명령줄 인자 디코딩에 실패한다.

### 2. Python 3.6이므로 패키지 버전을 고정해야 한다

`requirements.txt`에 버전을 비워 두면 pip가 3.6용 wheel이 없는 최신 버전을 골라
소스 빌드로 넘어간다. 실제로 `opencv-python`이 이렇게 **36분간 컴파일하다 실패**했다.
pip는 모든 패키지를 받은 뒤 한꺼번에 설치하므로, 하나가 깨지면 나머지도 함께 무산된다.

패키지를 추가할 때는 3.6용 wheel이 있는지 먼저 확인한다.

```bash
docker compose run --rm deepchem pip download --no-deps -d /tmp/dl <패키지명>
```

결과가 `.whl`이면 안전하고, `.tar.gz`(sdist)면 소스 빌드가 필요하다는 뜻이다.
순수 파이썬 패키지는 sdist여도 대개 문제없지만, C 확장이 있으면 위험하다.

### 3. 베이스 이미지의 패키지를 pip로 덮어쓰지 않는다

deepchem, rdkit, tensorflow, numpy, pandas, scikit-learn, matplotlib은 이미
이미지에 들어 있다. `requirements.txt`에 다시 적으면 이미지가 맞춰 둔 버전 조합이
깨질 수 있다. 이 파일에는 **이미지에 없는 것만** 적는다.

### 4. opencv는 headless 버전이라 `cv2.imshow`를 쓸 수 없다

컨테이너에 GUI가 없으므로 `opencv-python-headless`를 설치했다.
Chapter07 세포 이미지를 확인할 때는 matplotlib으로 그린다.

```python
import cv2, matplotlib.pyplot as plt
img = cv2.imread("path.png")
plt.imshow(cv2.cvtColor(img, cv2.COLOR_BGR2RGB))   # cv2.imshow 대신
```

### 5. Apple Silicon에서는 에뮬레이션으로 돌아 느리다

베이스 이미지가 `linux/amd64`만 제공하므로 `docker-compose.yml`에
`platform: linux/amd64`를 지정했다(호스트는 arm64). 에뮬레이션이라 네이티브보다 느리고,
학습 코드는 특히 체감된다. 또한 이미지가 CUDA 기반이지만 **Mac에서는 GPU를 쓸 수 없고**
CPU로만 동작한다.

### 6. Jupyter 토큰 인증이 꺼져 있다

`docker-compose.yml`의 `--NotebookApp.token=''`은 브라우저에서 바로 열기 위한 설정이다.
포트가 호스트에 열리므로 **같은 네트워크의 다른 기기에서도 접근할 수 있다.**
공용 네트워크에서는 이 옵션을 제거한다.

### 7. Docker Desktop의 디스크 크기를 줄이면 이미지가 전부 삭제된다

Docker Desktop은 디스크 이미지 용량을 **줄일 때** 기존 VM 디스크를 축소하지 못하고
새로 만든다. 이 과정에서 이미지 · 컨테이너 · 볼륨 · 빌드 캐시가 모두 사라진다.
(늘릴 때는 보존된다.) 베이스 이미지가 8.88GB라 다시 받는 데 시간이 걸리므로,
Settings → Resources에서 용량을 줄이기 전에 주의한다.

### 8. 재빌드가 필요한 경우

코드(`.py`, `.ipynb`)는 볼륨 마운트(`.:/workspace`)라 **수정해도 재빌드가 필요 없다.**
재빌드는 `requirements.txt`나 `Dockerfile`을 고칠 때만 필요하다.

```bash
docker compose build      # 명시적으로 빌드
docker compose up -d --build
```

`docker compose up`은 이미지가 이미 있으면 빌드를 건너뛴다.

### 9. 일부 챕터는 데이터를 따로 받아야 한다

저장소에 포함되지 않은 데이터는 각 챕터의 스크립트로 내려받는다.

```bash
Chapter07/get_data.sh            # BBBC005 세포 이미지
Chapter07/get_groundtruth.sh     # 정답 레이블
Chapter08/get_pretrained_model.sh # 사전학습 모델
```

이 스크립트들은 `wget`과 `unzip`을 사용하는데, **컨테이너에는 `unzip`이 없다**
(`wget`은 있다). 그대로 실행하면 다운로드까지만 되고 압축 해제에서 멈춘다.
호스트(macOS)에서 실행하는 편이 간단하다. 볼륨 마운트로 공유되므로 결과는
컨테이너에서 그대로 보인다.

컨테이너 안에서 실행해야 한다면 `unzip`을 먼저 설치한다.

```bash
docker compose exec deepchem bash -c "apt-get update && apt-get install -y unzip"
```

단, 이렇게 설치한 것은 컨테이너를 지우면(`docker compose down`) 사라진다.
계속 쓰려면 `Dockerfile`에 넣는다.
