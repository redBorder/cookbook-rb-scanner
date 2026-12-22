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
# Group of the user that runs the engine (webui on the managers, redborder-satellite on
# the proxies). It is created if missing: the package that owns it may be installed later
# in the same chef run. Without it, it is guessed from the existing groups.
attribute :engine_group, kind_of: String, default: nil
