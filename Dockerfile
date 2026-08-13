FROM deepchemio/deepchem:2.4.0

# 베이스 이미지는 deepchem을 base가 아니라 별도 conda 환경(/miniconda/envs/deepchem)에
# 설치해 두고, 그 환경을 자동으로 활성화하지 않는다. 그냥 python을 부르면
# 아무것도 깔려 있지 않은 base 환경(Python 3.8)이 잡히므로 PATH를 직접 잡아 준다.
# LANG/LC_ALL이 없으면 python이 명령줄 인자 디코딩에 실패한다.
ENV PATH=/miniconda/envs/deepchem/bin:/usr/local/nvidia/bin:/usr/local/cuda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/miniconda/bin \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

WORKDIR /workspace
