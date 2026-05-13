# My Article

This is a static component:

[hello name="world"]

This is a dynamic counter:

[counter start="25"]
[counter start="5"]
[counter start="5"]

Normal markdown still works, **bold** and _italic_.

[vancounter start="15"]
[vancounter start="16"]

[#some]
	[vancounter start="16"]
	# Testing
	
	[.some]
		# Testing
		[vancounter start="16"]
		
		[.some]
			# Testing
			[vancounter start="16"]
		
[#hero]
    # Hero!