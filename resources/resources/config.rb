# Cookbook:: rbscanner
# Resource:: config
actions :add, :remove, :register, :deregister
default_action :add

# The engine needs no configuration: the webui sends it every job. The
# attributes are kept for compatibility with the old callers.
attribute :cdomain, kind_of: String, default: 'redborder.cluster'
attribute :managers_all, kind_of: Array, default: []
attribute :scanner_nodes, kind_of: Array, default: []
attribute :rb_webui, kind_of: String, default: 'webui.service'
