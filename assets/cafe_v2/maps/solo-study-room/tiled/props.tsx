<?xml version="1.0" encoding="UTF-8"?>
<tileset version="1.10" tiledversion="1.11.0" name="props" tilewidth="48" tileheight="32" tilecount="3" columns="0" objectalignment="bottomleft">
 <grid orientation="orthogonal" width="1" height="1"/>
 <tile id="0" type="prop">
  <properties>
   <property name="prop" value="bookshelf"/>
   <property name="anchorX" type="float" value="24"/>
   <property name="anchorY" type="float" value="25"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/bookshelf.png" width="48" height="28"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="3" y="12" width="42" height="14"/>
  </objectgroup>
 </tile>
 <tile id="1" type="prop">
  <properties>
   <property name="prop" value="mini_jukebox"/>
   <property name="anchorX" type="float" value="10"/>
   <property name="anchorY" type="float" value="26"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/mini_jukebox.png" width="22" height="32"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="2" y="16" width="16" height="10"/>
  </objectgroup>
 </tile>
 <tile id="2" type="prop">
  <properties>
   <property name="prop" value="solo_window_desk"/>
   <property name="anchorX" type="float" value="27"/>
   <property name="anchorY" type="float" value="26"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/solo_window_desk.png" width="42" height="26"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="4" y="11" width="46" height="18"/>
  </objectgroup>
 </tile>
</tileset>
