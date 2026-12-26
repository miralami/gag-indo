--!strict
-- How many notifications stay on screen and what a repeat does. Four full-width toasts used to cover
-- the middle of a phone screen, three of them often saying the same thing.

local ToastPolicy = {}

ToastPolicy.maxVisible = 3
ToastPolicy.maxOnPhone = 2 -- a third one lies over the run button

export type Toast = { text: string, count: number }

-- Returns the new list, oldest first, and the toast to show or refresh.
function ToastPolicy.push(list: { Toast }, text: string, most: number?): ({ Toast }, Toast)
	local out = {}
	local toast: Toast = { text = text, count = 1 }
	for _, existing in list do
		if existing.text == text then
			toast = existing
			toast.count += 1
		else
			table.insert(out, existing)
		end
	end
	table.insert(out, toast)
	while #out > (most or ToastPolicy.maxVisible) do
		table.remove(out, 1)
	end
	return out, toast
end

function ToastPolicy.display(toast: Toast): string
	return if toast.count > 1 then `{toast.text}  x{toast.count}` else toast.text
end

return ToastPolicy
