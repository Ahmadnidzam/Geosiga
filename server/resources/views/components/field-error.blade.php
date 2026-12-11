@props(['name'])
@error($name) <p id="{{ $name }}-error" role="alert" class="error">{{ $message }}</p> @enderror
