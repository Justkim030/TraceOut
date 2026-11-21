import os

from celery import Celery

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')

app = Celery('staynest')
app.config_from_object('django.conf:settings', namespace='CELERY')
app.conf.imports = ('config.tasks',)
app.autodiscover_tasks()
