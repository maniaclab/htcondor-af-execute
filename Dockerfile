ARG BASE_IMAGE=hub.opensciencegrid.org/opensciencegrid/software-base:26-el9-release
FROM ${BASE_IMAGE}
ARG BASE_IMAGE

LABEL org.opencontainers.image.title="HTCondor ATLAS AF Execute image derived from ${BASE_IMAGE}"

RUN yum install -y \
  @development \
  jq \ 
  zsh \
  tcsh \
  git \ 
  bc \
  bind-utils \
  libaio \
  rng-tools \ 
  rsync \ 
  tcsh \ 
  time \ 
  wget \
  words \ 
  yum-utils \ 
  dos2unix \
  man-db \
  telnet 

#Install GPU libraries
#COPY repo/cuda.repo /etc/yum.repos.d/cuda.repo
#COPY repo/nvidia.repo /etc/yum.repos.d/nvidia.repo
#RUN yum install nvidia-driver-latest-dkms-535.86.10 -y
#RUN yum install cuda-12-1 -y 

RUN  dnf config-manager --add-repo https://developer.download.nvidia.com/compute/cuda/repos/rhel9/x86_64/cuda-rhel9.repo
RUN  dnf clean expire-cache
#RUN  dnf module install -y nvidia-driver:latest-dkms
RUN  dnf install -y cuda-toolkit-13.2.0-1
#RUN  dnf install -y nvidia-gds-12.8.1-1

#RUN yum install -y https://developer.download.nvidia.com/compute/cuda/repos/rhel7/x86_64/cuda-repo-rhel7-10.2.89-1.x86_64.rpm
#RUN rpm --import http://developer.download.nvidia.com/compute/cuda/repos/rhel7/x86_64/7fa2af80.pub
#RUN rpm --import http://developer.download.nvidia.com/compute/cuda/repos/rhel7/x86_64/D42D0685.pub
## These match the NVIDIA settings on the AF as of Oct 2023
#RUN yum localinstall -y https://developer.download.nvidia.com/compute/cuda/repos/rhel7/x86_64/nvidia-driver-branch-535-535.86.10-1.el7.x86_64.rpm
#RUN yum install -y cuda-12-2

RUN yum install -y https://linuxsoft.cern.ch/wlcg/centos7/x86_64/wlcg-repo-1.0.0-1.el7.noarch.rpm
RUN yum install -y https://linuxsoft.cern.ch/wlcg/el9/x86_64/wlcg-repo-1.0.0-1.el9.noarch.rpm 
RUN yum install -y HEP_OSlibs
RUN yum install -y python3-pip
RUN yum install -y condor-26.0.1-1.el9

RUN yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
RUN yum install -y docker-ce-cli

RUN yum-config-manager --add-repo https://mirror.grid.uchicago.edu/pub/mwt2/sw/el9
RUN yum install -y --nogpgcheck mwt2-sysview-worker

COPY condor/*.conf /etc/condor/config.d/
COPY supervisor/* /etc/supervisord.d/
COPY image-config/* /etc/osg/image-config.d/
COPY libexec/* /usr/local/libexec/
COPY scripts/condor_node_check.sh /usr/local/sbin/
COPY scripts/entrypoint.sh /bin/entrypoint.sh

COPY prometheus/exporter.py /app/

RUN pip install prometheus_client

RUN yum install -y python3-memcached
RUN yum install -y python3-redis
RUN chmod 755 /usr/local/sbin/condor_node_check.sh

# Igor's wrapper for singularity to make things work inside of K8S, requires OASIS CVMFS
ADD scripts/singularity_npid.sh /usr/bin/singularity

# Symlink python3 to python for certain jobs to work correctly
RUN ln -s /usr/bin/python3 /usr/bin/python

# Add the cron wrapper to hopefully prevent any weird issues with periodic sync
ADD scripts/sync_users_wrapper.sh /usr/local/sbin/sync_users_wrapper.sh

ENTRYPOINT ["/bin/entrypoint.sh"]
# Adding ENTRYPOINT clears CMD
CMD ["/usr/local/sbin/supervisord_startup.sh"]
